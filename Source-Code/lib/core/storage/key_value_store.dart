/// Abstraction for lightweight local key-value persistence.
///
/// Replace [InMemoryKeyValueStore] with a persistent adapter (for example
/// `shared_preferences` / `sqflite` / `flutter_secure_storage`) once Flutter
/// packages are installed in `pubspec.yaml` so values survive app restarts on
/// both Android and Flutter Web.
abstract interface class KeyValueStore {
  Future<String?> readString(String key);
  Future<void> writeString(String key, String value);

  Future<bool?> readBool(String key);
  Future<void> writeBool(String key, bool value);

  Future<void> remove(String key);
}

/// Process-local fallback store intended for unit tests and initial scaffolding
/// before persistent platform plugins are wired in.
///
/// NOTE: Data held in this fallback does NOT survive an app restart.
class InMemoryKeyValueStore implements KeyValueStore {
  final Map<String, Object> _entries = <String, Object>{};

  @override
  Future<String?> readString(String key) async {
    final Object? value = _entries[key];
    return value is String ? value : null;
  }

  @override
  Future<void> writeString(String key, String value) async {
    _entries[key] = value;
  }

  @override
  Future<bool?> readBool(String key) async {
    final Object? value = _entries[key];
    return value is bool ? value : null;
  }

  @override
  Future<void> writeBool(String key, bool value) async {
    _entries[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _entries.remove(key);
  }
}
