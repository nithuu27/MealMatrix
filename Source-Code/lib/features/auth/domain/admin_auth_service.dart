import 'dart:convert';
import 'dart:math';
import '../../../core/security/password_hasher.dart';
import '../domain/admin_account.dart';
import '../domain/admin_repository.dart';
import '../domain/auth_validators.dart';

/// Credentials submitted from the Admin Login screen.
class LoginInput {
  const LoginInput({
    required this.identifier,
    required this.password,
    this.rememberMe = false,
  });

  final String identifier;
  final String password;
  final bool rememberMe;
}

/// Offline recovery request verified against the stored salted recovery hash.
class RecoveryResetInput {
  const RecoveryResetInput({
    required this.identifier,
    required this.recoveryCode,
    required this.newPassword,
  });

  final String identifier;
  final String recoveryCode;
  final String newPassword;
}

/// Result returned when an offline recovery reset succeeds.
class RecoveryResetResult {
  const RecoveryResetResult({
    required this.account,
    required this.newOneTimeRecoveryCode,
  });

  final AdminAccount account;
  final String newOneTimeRecoveryCode;
}

/// Core local administrator authentication & session management service.
///
/// Security model:
/// - Offline-first device gating (NOT cloud authentication).
/// - Verifies passwords using salted PBKDF2-HMAC-SHA256 in constant time.
/// - Returns generic error messages to avoid leaking whether an account exists.
/// - Never logs passwords, tokens, recovery codes, or hashes.
class AdminAuthService {
  AdminAuthService({
    required AdminRepository adminRepository,
    required AdminSessionStore sessionStore,
    PasswordHasher? passwordHasher,
    DateTime Function()? clock,
    Random? random,
  })  : _adminRepository = adminRepository,
        _sessionStore = sessionStore,
        _hasher = passwordHasher ?? Pbkdf2PasswordHasher(),
        _clock = clock ?? DateTime.now,
        _random = random ?? Random.secure();

  static const Duration standardSessionDuration = Duration(hours: 24);
  static const Duration rememberedSessionDuration = Duration(days: 30);

  final AdminRepository _adminRepository;
  final AdminSessionStore _sessionStore;
  final PasswordHasher _hasher;
  final DateTime Function() _clock;
  final Random _random;

  Future<AdminSession> login(LoginInput input) async {
    final String identifier = input.identifier.trim();
    if (identifier.isEmpty || input.password.isEmpty) {
      throw const AdminAuthException(
        AdminAuthErrorCode.invalidInput,
        'Enter both your email/mobile number and password.',
      );
    }

    final AdminAccount? account =
        await _adminRepository.findByIdentifier(identifier);
    if (account == null) {
      throw const AdminAuthException(
        AdminAuthErrorCode.invalidCredentials,
        'Invalid email/mobile number or password.',
      );
    }

    final bool valid = _hasher.verify(
      plainText: input.password,
      hashBase64: account.passwordHash,
      saltBase64: account.passwordSalt,
      iterations: account.hashIterations,
    );

    if (!valid) {
      throw const AdminAuthException(
        AdminAuthErrorCode.invalidCredentials,
        'Invalid email/mobile number or password.',
      );
    }

    final DateTime nowUtc = _clock().toUtc();
    final Duration ttl = input.rememberMe
        ? rememberedSessionDuration
        : standardSessionDuration;
    final AdminSession session = AdminSession(
      token: _generateOpaqueToken(),
      adminId: account.id,
      rememberMe: input.rememberMe,
      createdAtIso: nowUtc.toIso8601String(),
      expiresAtIso: nowUtc.add(ttl).toIso8601String(),
    );

    await _sessionStore.saveSession(session);
    return session;
  }

  /// Restores an existing session if valid, unexpired, and backed by an account.
  /// Clears stale or invalid sessions automatically.
  Future<AdminSession?> restoreActiveSession() async {
    final AdminSession? session = await _sessionStore.readSession();
    if (session == null) return null;

    if (session.isExpiredAt(_clock().toUtc())) {
      await _sessionStore.clearSession();
      return null;
    }

    final AdminAccount? account =
        await _adminRepository.findById(session.adminId);
    if (account == null) {
      await _sessionStore.clearSession();
      return null;
    }

    return session;
  }

  /// Clears only the active session while preserving all stored app data.
  Future<void> logout() async {
    await _sessionStore.clearSession();
  }

  /// Resets the administrator password using the offline one-time recovery code,
  /// rotates a new recovery code, and invalidates any existing session.
  Future<RecoveryResetResult> resetPasswordWithRecovery(
    RecoveryResetInput input,
  ) async {
    final String identifier = input.identifier.trim();
    final String normalizedCode =
        RecoveryCodeGenerator.normalize(input.recoveryCode);

    if (identifier.isEmpty || normalizedCode.isEmpty) {
      throw const AdminAuthException(
        AdminAuthErrorCode.invalidInput,
        'Enter your account email/mobile and recovery code.',
      );
    }

    final String? passwordError =
        AuthValidators.validatePassword(input.newPassword);
    if (passwordError != null) {
      throw AdminAuthException(AdminAuthErrorCode.invalidInput, passwordError);
    }

    final AdminAccount? account =
        await _adminRepository.findByIdentifier(identifier);
    if (account == null) {
      throw const AdminAuthException(
        AdminAuthErrorCode.invalidRecoveryCode,
        'Account or recovery code could not be verified.',
      );
    }

    final bool codeValid = _hasher.verify(
      plainText: normalizedCode,
      hashBase64: account.recoveryCodeHash,
      saltBase64: account.recoveryCodeSalt,
      iterations: account.hashIterations,
    );
    if (!codeValid) {
      throw const AdminAuthException(
        AdminAuthErrorCode.invalidRecoveryCode,
        'Account or recovery code could not be verified.',
      );
    }

    final HashedSecret newPasswordDigest = _hasher.hash(input.newPassword);
    final String newRecoveryCode =
        RecoveryCodeGenerator.generate(random: _random);
    final HashedSecret newRecoveryDigest = _hasher.hash(
      RecoveryCodeGenerator.normalize(newRecoveryCode),
    );
    final String nowIso = _clock().toUtc().toIso8601String();

    final AdminAccount updated = AdminAccount(
      id: account.id,
      fullName: account.fullName,
      email: account.email,
      countryCode: account.countryCode,
      mobileNumber: account.mobileNumber,
      passwordHash: newPasswordDigest.hashBase64,
      passwordSalt: newPasswordDigest.saltBase64,
      hashIterations: newPasswordDigest.iterations,
      recoveryCodeHash: newRecoveryDigest.hashBase64,
      recoveryCodeSalt: newRecoveryDigest.saltBase64,
      acceptedTermsAtIso: account.acceptedTermsAtIso,
      createdAtIso: account.createdAtIso,
      updatedAtIso: nowIso,
    );

    await _adminRepository.updateAccount(updated);
    await _sessionStore.clearSession();

    return RecoveryResetResult(
      account: updated,
      newOneTimeRecoveryCode: newRecoveryCode,
    );
  }

  String _generateOpaqueToken() {
    final List<int> bytes = List<int>.generate(32, (_) => _random.nextInt(256));
    return base64UrlEncode(bytes);
  }
}
