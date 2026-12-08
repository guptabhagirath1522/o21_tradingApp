import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Minimal persistence port so repositories stay testable without plugins.
abstract interface class KeyValueStore {
  String? read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SharedPreferencesStore implements KeyValueStore {
  SharedPreferencesStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  String? read(String key) => _prefs.getString(key);

  @override
  Future<void> write(String key, String value) async {
    final ok = await _prefs.setString(key, value);
    if (!ok) throw StorageException('Failed to save "$key"');
  }

  @override
  Future<void> delete(String key) => _prefs.remove(key);
}

/// Used in tests, and as a fallback when platform storage is unavailable.
class InMemoryStore implements KeyValueStore {
  InMemoryStore([Map<String, String>? initial]) : _values = {...?initial};

  final Map<String, String> _values;

  @override
  String? read(String key) => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> delete(String key) async => _values.remove(key);
}

class StorageException implements Exception {
  const StorageException(this.message);
  final String message;

  @override
  String toString() => 'StorageException: $message';
}

/// Decodes a JSON object stored under [key].
///
/// Returns `null` when nothing is stored. Corrupt or unexpected data is logged
/// and also treated as absent so the app can start from defaults instead of
/// crashing on launch.
Map<String, Object?>? readJsonObject(KeyValueStore store, String key) {
  final raw = store.read(key);
  if (raw == null) return null;
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, Object?>) return decoded;
    throw const FormatException('Expected a JSON object');
  } on FormatException catch (error) {
    debugPrint('Ignoring corrupt data for "$key": $error');
    return null;
  }
}
