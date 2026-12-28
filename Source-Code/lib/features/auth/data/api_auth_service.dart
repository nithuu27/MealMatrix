import '../../../core/network/meal_matrix_api_client.dart';

/// Authenticated user snapshot returned by Spring Boot `/api/auth/*`.
class ApiUserProfile {
  const ApiUserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.countryCode,
    required this.mobileNumber,
    required this.role,
  });

  final String id;
  final String fullName;
  final String email;
  final String countryCode;
  final String mobileNumber;
  final String role;

  factory ApiUserProfile.fromJson(Map<String, dynamic> json) {
    return ApiUserProfile(
      id: (json['id'] as String?) ?? '',
      fullName: (json['fullName'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      countryCode: (json['countryCode'] as String?) ?? '+91',
      mobileNumber: (json['mobileNumber'] as String?) ?? '',
      role: (json['role'] as String?) ?? 'MEMBER',
    );
  }
}

/// Real REST-API authentication service connecting Flutter to Spring Boot +
/// BCrypt + revocable JWT sessions stored in [SecureTokenStore].
///
/// Never uses fake users, fake OTPs, or hardcoded passwords.
class ApiAuthService {
  ApiAuthService(this._client);

  final MealMatrixApiClient _client;

  Future<ApiUserProfile> registerAdmin({
    required String fullName,
    required String email,
    String countryCode = '+91',
    required String mobileNumber,
    required String password,
  }) async {
    final Map<String, dynamic> res = await _client.registerAdmin(
      fullName: fullName.trim(),
      email: email.trim(),
      countryCode: countryCode,
      mobileNumber: mobileNumber.trim(),
      password: password,
    );
    return ApiUserProfile.fromJson(res['user'] as Map<String, dynamic>);
  }

  Future<ApiUserProfile> registerMember({
    required String fullName,
    required String email,
    String countryCode = '+91',
    required String mobileNumber,
    required String password,
  }) async {
    final Map<String, dynamic> res = await _client.registerMember(
      fullName: fullName.trim(),
      email: email.trim(),
      countryCode: countryCode,
      mobileNumber: mobileNumber.trim(),
      password: password,
    );
    return ApiUserProfile.fromJson(res['user'] as Map<String, dynamic>);
  }

  Future<ApiUserProfile> login({
    required String identifier,
    required String password,
    bool rememberMe = false,
  }) async {
    final Map<String, dynamic> res = await _client.login(
      identifier: identifier.trim(),
      password: password,
      rememberMe: rememberMe,
    );
    return ApiUserProfile.fromJson(res['user'] as Map<String, dynamic>);
  }

  Future<ApiUserProfile?> restoreSession() async {
    final String? token = await _client.tokenStore.readToken();
    if (token == null || token.isEmpty) return null;
    try {
      final Map<String, dynamic> profile = await _client.me();
      return ApiUserProfile.fromJson(profile);
    } on ApiClientException catch (e) {
      if (e.kind == ApiErrorKind.unauthorized ||
          e.kind == ApiErrorKind.forbidden) {
        await _client.tokenStore.clearToken();
        return null;
      }
      rethrow;
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) =>
      _client.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );

  Future<Map<String, dynamic>> getForgotPasswordInfo() =>
      _client.forgotPasswordInfo();

  Future<void> logout() => _client.logout();
}
