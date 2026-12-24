import 'dart:convert';
import 'dart:math';
import '../../../core/security/password_hasher.dart';
import '../../../core/storage/key_value_store.dart';
import '../domain/admin_account.dart';
import '../domain/admin_repository.dart';
import '../domain/auth_validators.dart';

/// Offline-first local repository for MealMatrix administrator accounts.
///
/// Security guarantees:
/// - Never stores plain-text passwords or plain-text recovery codes.
/// - Never logs secrets, hashes, or account credentials.
/// - Strictly blocks creating a second unrestricted initial administrator.
class LocalAdminRepository implements AdminRepository {
  LocalAdminRepository({
    required KeyValueStore store,
    PasswordHasher? passwordHasher,
    DateTime Function()? clock,
  })  : _store = store,
        _hasher = passwordHasher ?? Pbkdf2PasswordHasher(),
        _clock = clock ?? DateTime.now;

  static const String storageKey = 'mealmatrix_admin_accounts_v1';

  final KeyValueStore _store;
  final PasswordHasher _hasher;
  final DateTime Function() _clock;

  Future<List<AdminAccount>> _loadAll() async {
    final String? raw = await _store.readString(storageKey);
    if (raw == null || raw.isEmpty) return <AdminAccount>[];
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! List) return <AdminAccount>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(AdminAccount.fromJson)
          .toList(growable: true);
    } on FormatException {
      throw const AdminAuthException(
        AdminAuthErrorCode.storageFailure,
        'Unable to read saved administrator data.',
      );
    }
  }

  Future<void> _saveAll(List<AdminAccount> accounts) async {
    final String encoded = jsonEncode(
      accounts.map((account) => account.toJson()).toList(growable: false),
    );
    await _store.writeString(storageKey, encoded);
  }

  @override
  Future<int> countAdmins() async => (await _loadAll()).length;

  @override
  Future<bool> hasAdmin() async => (await countAdmins()) > 0;

  @override
  Future<AdminAccount?> findById(String id) async {
    final List<AdminAccount> accounts = await _loadAll();
    for (final AdminAccount account in accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  @override
  Future<AdminAccount?> findByEmail(String email) async {
    final String normalized = email.trim().toLowerCase();
    final List<AdminAccount> accounts = await _loadAll();
    for (final AdminAccount account in accounts) {
      if (account.email == normalized) return account;
    }
    return null;
  }

  @override
  Future<AdminAccount?> findByIdentifier(String identifier) async {
    final String trimmed = identifier.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.contains('@')) {
      return findByEmail(trimmed);
    }
    final String normalizedDigits = AuthValidators.normalizeMobile(trimmed);
    final List<AdminAccount> accounts = await _loadAll();
    for (final AdminAccount account in accounts) {
      if (account.mobileNumber == normalizedDigits ||
          '${account.countryCode}${account.mobileNumber}' ==
              trimmed.replaceAll(RegExp(r'[\s\-()]'), '')) {
        return account;
      }
    }
    return null;
  }

  @override
  Future<void> updateAccount(AdminAccount account) async {
    final List<AdminAccount> accounts = await _loadAll();
    final int index = accounts.indexWhere((a) => a.id == account.id);
    if (index == -1) {
      throw const AdminAuthException(
        AdminAuthErrorCode.invalidCredentials,
        'Administrator account could not be found.',
      );
    }
    accounts[index] = account;
    await _saveAll(accounts);
  }

  @override
  Future<AdminRegistrationResult> registerFirstAdmin(
    RegisterAdminInput input,
  ) async {
    // Enforce first-admin-only protection even if invoked outside the UI.
    final List<AdminAccount> existing = await _loadAll();
    if (existing.isNotEmpty) {
      throw const AdminAuthException(
        AdminAuthErrorCode.adminAlreadyExists,
        'An administrator account has already been created on this device. '
        'Please sign in instead.',
      );
    }

    final CountryMobileRule rule =
        CountryMobileRule.byDialCode(input.countryCode);

    final String? nameError = AuthValidators.validateFullName(input.fullName);
    if (nameError != null) {
      throw AdminAuthException(AdminAuthErrorCode.invalidInput, nameError);
    }
    final String? emailError = AuthValidators.validateEmail(input.email);
    if (emailError != null) {
      throw AdminAuthException(AdminAuthErrorCode.invalidInput, emailError);
    }
    final String? mobileError =
        AuthValidators.validateMobile(input.mobileNumber, rule);
    if (mobileError != null) {
      throw AdminAuthException(AdminAuthErrorCode.invalidInput, mobileError);
    }
    final String? passwordError =
        AuthValidators.validatePassword(input.password);
    if (passwordError != null) {
      throw AdminAuthException(AdminAuthErrorCode.invalidInput, passwordError);
    }
    if (!input.acceptedTerms) {
      throw const AdminAuthException(
        AdminAuthErrorCode.invalidInput,
        'Please accept the Terms and Conditions to continue.',
      );
    }

    final String normalizedEmail = input.email.trim().toLowerCase();
    if (existing.any((a) => a.email == normalizedEmail)) {
      throw const AdminAuthException(
        AdminAuthErrorCode.duplicateEmail,
        'An account with this email already exists.',
      );
    }

    final HashedSecret passwordDigest = _hasher.hash(input.password);
    final String recoveryCode = RecoveryCodeGenerator.generate();
    final HashedSecret recoveryDigest = _hasher.hash(
      RecoveryCodeGenerator.normalize(recoveryCode),
    );
    final String nowIso = _clock().toUtc().toIso8601String();

    final AdminAccount account = AdminAccount(
      id: _generateId(),
      fullName: input.fullName.trim(),
      email: normalizedEmail,
      countryCode: rule.dialCode,
      mobileNumber: AuthValidators.normalizeMobile(input.mobileNumber),
      passwordHash: passwordDigest.hashBase64,
      passwordSalt: passwordDigest.saltBase64,
      hashIterations: passwordDigest.iterations,
      recoveryCodeHash: recoveryDigest.hashBase64,
      recoveryCodeSalt: recoveryDigest.saltBase64,
      acceptedTermsAtIso: nowIso,
      createdAtIso: nowIso,
      updatedAtIso: nowIso,
    );

    existing.add(account);
    await _saveAll(existing);

    return AdminRegistrationResult(
      account: account,
      oneTimeRecoveryCode: recoveryCode,
    );
  }

  static String _generateId() {
    final Random rng = Random.secure();
    final List<int> bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0F) | 0x40;
    bytes[8] = (bytes[8] & 0x3F) | 0x80;
    final String hex = bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-'
        '${hex.substring(20, 32)}';
  }
}
