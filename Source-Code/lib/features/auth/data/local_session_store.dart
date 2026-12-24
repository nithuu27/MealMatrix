import 'dart:convert';
import '../../../core/storage/key_value_store.dart';
import '../domain/admin_repository.dart';

/// Stores the active MealMatrix [AdminSession] behind [KeyValueStore].
///
/// Never stores plain-text passwords. Replace the underlying [KeyValueStore]
/// with `flutter_secure_storage` (Android Keystore) / session-scoped encrypted
/// Web storage once platform packages are installed in `pubspec.yaml`.
class LocalAdminSessionStore implements AdminSessionStore {
  LocalAdminSessionStore(this._store);

  static const String storageKey = 'mealmatrix_admin_session_v1';

  final KeyValueStore _store;

  @override
  Future<AdminSession?> readSession() async {
    final String? raw = await _store.readString(storageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return AdminSession.fromJson(decoded);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> saveSession(AdminSession session) async {
    await _store.writeString(storageKey, jsonEncode(session.toJson()));
  }

  @override
  Future<void> clearSession() async {
    await _store.remove(storageKey);
  }
}
