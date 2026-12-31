import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Keeps the last good answer to every read, so a screen can show saved data
/// at once and refresh behind it.
///
/// Lives in the phone's private cache folder and is wiped on sign-out. Aadhaar
/// numbers are never written. Browsers get no copy at all: their storage is
/// open to anyone at the same computer.
class SavedReplies extends Interceptor {
  SavedReplies({Future<Directory?> Function()? folder})
      : _openFolder = folder ?? _defaultFolder;

  static const _maxAge = Duration(days: 14);
  static const _maxFiles = 120;
  static final Object _zoneKey = Object();

  final Future<Directory?> Function() _openFolder;
  Future<Directory?>? _folder;

  /// Bumped by [clear], so an answer that was already on its way for the last
  /// person signed in is not saved for the next one.
  int _session = 0;

  static Future<Directory?> _defaultFolder() async {
    if (kIsWeb) return null;
    final cache = await getApplicationCacheDirectory();
    return Directory('${cache.path}/saved_replies');
  }

  Future<Directory?> _dir() => _folder ??= () async {
        try {
          return await (await _openFolder())?.create(recursive: true);
        } catch (e) {
          debugPrint('Saved replies unavailable: $e');
          return null;
        }
      }();

  /// Runs [load] against saved answers only; nothing leaves the phone.
  /// Returns null unless every read it makes was saved.
  Future<({T data, DateTime at})?> read<T>(Future<T> Function() load) async {
    if (await _dir() == null) return null;
    final reading = _SavedRead();
    try {
      final data = await runZoned(load, zoneValues: {_zoneKey: reading});
      final at = reading.oldest;
      return at == null || reading.missed ? null : (data: data, at: at);
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() async {
    _session++;
    final dir = await _dir();
    _folder = null;
    try {
      if (dir != null && await dir.exists()) await dir.delete(recursive: true);
    } catch (e) {
      debugPrint('Saved replies not cleared: $e');
    }
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final reading = Zone.current[_zoneKey];
    if (reading is! _SavedRead) {
      options.extra['_savedSession'] = _session;
      return handler.next(options);
    }
    final saved = _canSave(options) ? await _load(options) : null;
    if (saved == null) {
      reading.missed = true;
      return handler.reject(
        DioException(requestOptions: options, error: 'Not saved'),
      );
    }
    reading.add(saved.at);
    handler.resolve(
      Response(requestOptions: options, statusCode: 200, data: saved.data),
    );
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final options = response.requestOptions;
    if (response.statusCode == 200 &&
        _canSave(options) &&
        options.extra['_savedSession'] == _session) {
      unawaited(_store(options, response.data));
    }
    handler.next(response);
  }

  static bool _canSave(RequestOptions options) =>
      options.method == 'GET' &&
      options.extra['_skipAuth'] != true &&
      !options.path.contains('/auth/');

  /// Where the person stands changes with every step, so it is left out;
  /// otherwise nothing saved would ever be found again.
  static String _name(RequestOptions options) {
    final query = [
      for (final e in options.queryParameters.entries)
        if (e.key != 'lat' && e.key != 'lng') '${e.key}=${e.value}',
    ]..sort();
    final address = '${options.path}?${query.join('&')}';
    // Two small hashes, because a browser cannot hold one 64-bit number.
    var a = 17, b = 5381;
    for (final unit in address.codeUnits) {
      a = (a * 31 + unit) & 0x3fffffff;
      b = (b * 33 ^ unit) & 0x3fffffff;
    }
    return '${a.toRadixString(36)}_${b.toRadixString(36)}'
        '_${address.length}.json';
  }

  Future<({Object? data, DateTime at})?> _load(RequestOptions options) async {
    final dir = await _dir();
    if (dir == null) return null;
    try {
      final file = File('${dir.path}/${_name(options)}');
      if (!await file.exists()) return null;
      final at = await file.lastModified();
      if (DateTime.now().difference(at) > _maxAge) return null;
      return (data: jsonDecode(await file.readAsString()), at: at);
    } catch (_) {
      return null;
    }
  }

  Future<void> _store(RequestOptions options, Object? data) async {
    final session = _session;
    final dir = await _dir();
    if (dir == null) return;
    try {
      final body = jsonEncode(_withoutAadhaar(data));
      final file = File('${dir.path}/${_name(options)}');
      // Written aside, then moved, so a crash never leaves half a file.
      final draft = File('${file.path}.${options.hashCode}.tmp');
      await draft.writeAsString(body, flush: true);
      if (session != _session) return;
      await draft.rename(file.path);
      await _prune(dir);
    } catch (e) {
      debugPrint('Reply not saved: $e');
    }
  }

  static Object? _withoutAadhaar(Object? value) => switch (value) {
        final Map<dynamic, dynamic> map => {
            for (final e in map.entries)
              if (!'${e.key}'.toLowerCase().contains('aadh'))
                '${e.key}': _withoutAadhaar(e.value),
          },
        final List<dynamic> list => [for (final v in list) _withoutAadhaar(v)],
        _ => value,
      };

  Future<void> _prune(Directory dir) async {
    final files = await dir.list().where((f) => f is File).toList();
    if (files.length <= _maxFiles) return;
    final dated = [for (final f in files) (f, (await f.stat()).modified)]
      ..sort((a, b) => a.$2.compareTo(b.$2));
    for (final (file, _) in dated.take(files.length - _maxFiles)) {
      await file.delete();
    }
  }
}

class _SavedRead {
  DateTime? oldest;
  bool missed = false;

  void add(DateTime at) {
    if (oldest == null || at.isBefore(oldest!)) oldest = at;
  }
}
