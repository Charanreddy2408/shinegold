import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shine_gold/core/network/dio_client.dart';
import 'package:shine_gold/core/network/saved_replies.dart';
import 'package:shine_gold/shared/providers/saved_data.dart';

/// A server that can be switched off, held back, and counted.
class _Server implements HttpClientAdapter {
  Object? body = {'name': 'Hilltop', 'aadhar_number': '123412341234'};
  bool offline = false;
  Completer<void>? hold;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    if (hold != null) await hold!.future;
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('a list that could not be loaded is not called empty', () {
    String? line(Saved<List<int>> saved) => saved.caption(
          loading: 'Loading',
          loaded: '${saved.data?.length ?? 0} farms',
        );
    expect(line(const Saved()), 'Loading');
    expect(line(const Saved(error: 'no signal')), isNull);
    expect(line(const Saved(data: [], error: 'no signal')), '0 farms');
    expect(line(const Saved(data: [1, 2])), '2 farms');
  });

  test('a source that throws at once still ends in an error', () async {
    final saved = SavedNotifier<int>(
      DioClient().savedReplies,
      () => throw StateError('no'),
    );
    await saved.refresh();
    expect(saved.state.error, isStateError);
    expect(saved.state.refreshing, isFalse);
  });

  late Directory folder;
  late _Server server;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('saved_replies_test');
    server = _Server();
  });
  tearDown(() async {
    // Let the last write finish; Windows will not delete an open file.
    await Future<void>.delayed(const Duration(milliseconds: 120));
    try {
      folder.deleteSync(recursive: true);
    } on FileSystemException {
      // Still held by a virus scanner or another run. It is a temp folder.
    }
  });

  /// A fresh app start that finds whatever the last one saved.
  DioClient start() {
    final client = DioClient(
      savedReplies: SavedReplies(
        folder: () async => Directory('${folder.path}/replies'),
      ),
    );
    client.dio.httpClientAdapter = server;
    return client;
  }

  Future<String> loadName(DioClient client, {double lat = 1}) async {
    final reply = await client.dio.get<dynamic>(
      '/farms/1',
      queryParameters: {'lat': lat, 'page': 1},
    );
    return (reply.data as Map)['name'] as String;
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 80));

  /// Waits for something to happen instead of guessing how long it takes.
  Future<void> until(bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }

  test('second start offline shows the saved farm and says why', () async {
    final first = start();
    await SavedNotifier(first.savedReplies, () => loadName(first)).refresh();
    await settle();

    server.offline = true;
    final again = start();
    final notifier =
        SavedNotifier(again.savedReplies, () => loadName(again, lat: 9));
    await notifier.refresh();
    expect(notifier.state.data, 'Hilltop');
    expect(notifier.state.at, isNotNull);
    expect(notifier.state.error, isNotNull);
  });

  test('saved data arrives before the server answers', () async {
    final first = start();
    await loadName(first);
    await until(
      () => folder
          .listSync(recursive: true)
          .any((f) => f.path.endsWith('.json')),
    );

    server
      ..body = {'name': 'New name'}
      ..hold = Completer<void>();
    final again = start();
    final notifier = SavedNotifier(again.savedReplies, () => loadName(again));
    final done = notifier.refresh();
    await until(() => notifier.state.data != null);
    expect(notifier.state.data, 'Hilltop');
    expect(notifier.state.refreshing, isTrue);
    server.hold!.complete();
    await done;
    expect(notifier.state.data, 'New name');
    expect(notifier.state.refreshing, isFalse);
  });

  test('nothing saved and no network is an error, not a blank', () async {
    server.offline = true;
    final client = start();
    final notifier = SavedNotifier(client.savedReplies, () => loadName(client));
    await notifier.refresh();
    expect(notifier.state.data, isNull);
    expect(notifier.state.error, isNotNull);
  });

  test('Aadhaar numbers never reach the disk', () async {
    await loadName(start());
    await settle();
    final files = folder.listSync(recursive: true).whereType<File>().toList();
    expect(files, isNotEmpty);
    for (final file in files) {
      expect(file.readAsStringSync(), isNot(contains('123412341234')));
    }
  });

  test('sign-out wipes everything, even a reply still on its way', () async {
    final client = start();
    await loadName(client);
    await settle();
    server.hold = Completer<void>();
    final late = loadName(client);
    await settle();
    await client.savedReplies.clear();
    server.hold!.complete();
    await late;
    await settle();
    expect(folder.listSync(recursive: true).whereType<File>(), isEmpty);
  });

  test('reading saved data never sends anything', () async {
    final client = start();
    final result = await client.savedReplies.read(() async {
      await client.dio.post<dynamic>('/visits');
      return 1;
    });
    expect(result, isNull);
    expect(server.calls, 0);
  });

  group('change', () {
    late DioClient client;
    late SavedNotifier<String> farm;

    setUp(() async {
      client = start();
      farm = SavedNotifier(client.savedReplies, () => loadName(client));
      await farm.refresh();
    });

    test('shows at once, before the server answers', () async {
      final sent = Completer<void>();
      final done = farm.change(apply: (_) => 'Mine', send: () => sent.future);
      expect(farm.state.data, 'Mine');
      server.body = {'name': 'Mine'};
      sent.complete();
      await done;
      expect(farm.state.data, 'Mine');
    });

    test('goes back when sending fails', () async {
      await expectLater(
        farm.change(
          apply: (_) => 'Mine',
          send: () async => throw const SocketException('offline'),
        ),
        throwsA(isA<SocketException>()),
      );
      expect(farm.state.data, 'Hilltop');
    });

    test('an older refresh cannot undo it', () async {
      server.hold = Completer<void>();
      final refresh = farm.refresh();
      final sent = Completer<void>();
      final change = farm.change(apply: (_) => 'Mine', send: () => sent.future);
      server.hold!.complete();
      server.hold = null;
      await refresh;
      await settle();
      expect(farm.state.data, 'Mine');
      server.body = {'name': 'Mine'};
      sent.complete();
      await change;
    });
  });

  test('ensure does not ask twice for something just loaded', () async {
    final client = start();
    final farm = SavedNotifier(client.savedReplies, () => loadName(client));
    await Future.wait([farm.ensure(), farm.ensure()]);
    await farm.ensure();
    expect(server.calls, 1);
  });
}
