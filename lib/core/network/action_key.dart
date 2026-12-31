import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

const _uuid = Uuid();

/// Names one thing a person did, such as "save this farm".
///
/// Make it when the action starts and send the same key on every retry, so a
/// double tap or a lost reply can never save the same thing twice.
String newActionKey() => _uuid.v4();

/// A second key that is always the same for [key], for the one case where the
/// first try was cancelled and has to be started over.
String restartActionKey(String key) => _uuid.v5(Namespace.url.value, key);

/// Adds the key to a request. The server ignores it until it supports it.
Options? actionOptions(String? key) =>
    key == null ? null : Options(headers: {'Idempotency-Key': key});
