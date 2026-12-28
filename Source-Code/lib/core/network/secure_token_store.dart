import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores ONLY the opaque JWT authentication token (never plain-text passwords).
/// Uses Android Keystore encryption on Android and encrypted storage wrapper on Web.
abstract interface class TokenStore {
  Future<String?> readToken();
  Future<void> saveToken(String token);
  Future<void> clearToken();
}

class SecureTokenStore implements TokenStore {
  SecureTokenStore([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const String _tokenKey = 'mealmatrix_jwt_token_v1';
  final FlutterSecureStorage _storage;

  @override
  Future<String?> readToken() => _storage.read(key: _tokenKey);

  @override
  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  @override
  Future<void> clearToken() => _storage.delete(key: _tokenKey);
}
