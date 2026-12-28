import 'package:shared_preferences/shared_preferences.dart';
import 'key_value_store.dart';

/// Persistent [KeyValueStore] backed by `shared_preferences` on both
/// Android and Flutter Web.
///
/// NOTE: Stores only non-secret preferences, salted PBKDF2 hashes, opaque
/// session references, and structured local snapshots. Opaque JWT bearer
/// tokens for the Spring Boot REST API are stored separately in
/// [SecureTokenStore] (`flutter_secure_storage`).
class SharedPreferencesKeyValueStore implements KeyValueStore {
  SharedPreferencesKeyValueStore(this._prefs);

  final SharedPreferences _prefs;

  static Future<SharedPreferencesKeyValueStore> create() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return SharedPreferencesKeyValueStore(prefs);
  }

  @override
  Future<String?> readString(String key) async => _prefs.getString(key);

  @override
  Future<void> writeString(String key, String value) async {
    await _prefs.setString(key, value);
  }

  @override
  Future<bool?> readBool(String key) async => _prefs.getBool(key);

  @override
  Future<void> writeBool(String key, bool value) async {
    await _prefs.setBool(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }
}
