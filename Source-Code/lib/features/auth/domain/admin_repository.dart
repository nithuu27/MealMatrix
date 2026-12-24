import 'admin_account.dart';

/// Error codes raised during local administrator authentication operations.
enum AdminAuthErrorCode {
  adminAlreadyExists,
  duplicateEmail,
  invalidCredentials,
  invalidRecoveryCode,
  sessionExpired,
  unauthenticated,
  invalidInput,
  storageFailure,
}

/// Typed authentication exception with safe, user-friendly messages.
class AdminAuthException implements Exception {
  const AdminAuthException(this.code, this.message);

  final AdminAuthErrorCode code;
  final String message;

  @override
  String toString() => 'AdminAuthException(${code.name}): $message';
}

/// Input payload for creating the initial MealMatrix administrator account.
class RegisterAdminInput {
  const RegisterAdminInput({
    required this.fullName,
    required this.email,
    required this.countryCode,
    required this.mobileNumber,
    required this.password,
    required this.acceptedTerms,
  });

  final String fullName;
  final String email;
  final String countryCode;
  final String mobileNumber;
  final String password;
  final bool acceptedTerms;
}

/// Returned once immediately after initial registration so the administrator
/// can record the offline recovery code safely.
class AdminRegistrationResult {
  const AdminRegistrationResult({
    required this.account,
    required this.oneTimeRecoveryCode,
  });

  final AdminAccount account;

  /// Plain-text recovery code displayed ONCE. Never persisted unhashed.
  final String oneTimeRecoveryCode;
}

/// Repository contract for local administrator account storage.
abstract interface class AdminRepository {
  Future<bool> hasAdmin();
  Future<int> countAdmins();
  Future<AdminAccount?> findById(String id);
  Future<AdminAccount?> findByEmail(String email);
  Future<AdminAccount?> findByIdentifier(String identifier);

  /// Creates the very first administrator account.
  ///
  /// Implementations MUST reject calls once an administrator already exists.
  Future<AdminRegistrationResult> registerFirstAdmin(RegisterAdminInput input);

  /// Updates an existing administrator record (for example, after a verified
  /// password reset or profile update).
  Future<void> updateAccount(AdminAccount account);
}

/// Active authenticated session stored without any plain-text password.
class AdminSession {
  const AdminSession({
    required this.token,
    required this.adminId,
    required this.rememberMe,
    required this.createdAtIso,
    required this.expiresAtIso,
  });

  final String token;
  final String adminId;
  final bool rememberMe;
  final String createdAtIso;
  final String expiresAtIso;

  bool isExpiredAt(DateTime nowUtc) {
    final DateTime? expires = DateTime.tryParse(expiresAtIso)?.toUtc();
    if (expires == null) return true;
    return !nowUtc.isBefore(expires);
  }

  Map<String, Object> toJson() => <String, Object>{
        'token': token,
        'admin_id': adminId,
        'remember_me': rememberMe,
        'created_at': createdAtIso,
        'expires_at': expiresAtIso,
      };

  factory AdminSession.fromJson(Map<String, dynamic> json) {
    return AdminSession(
      token: json['token'] as String,
      adminId: json['admin_id'] as String,
      rememberMe: json['remember_me'] as bool? ?? false,
      createdAtIso: json['created_at'] as String,
      expiresAtIso: json['expires_at'] as String,
    );
  }

  @override
  String toString() =>
      'AdminSession(adminId: $adminId, rememberMe: $rememberMe, '
      'token: [REDACTED], expiresAtIso: $expiresAtIso)';
}

/// Abstraction for secure local session persistence.
abstract interface class AdminSessionStore {
  Future<AdminSession?> readSession();
  Future<void> saveSession(AdminSession session);
  Future<void> clearSession();
}
