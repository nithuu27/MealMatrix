import 'package:flutter_test/flutter_test.dart';
import 'package:mealmatrix/core/security/password_hasher.dart';
import 'package:mealmatrix/core/storage/key_value_store.dart';
import 'package:mealmatrix/features/auth/data/local_admin_repository.dart';
import 'package:mealmatrix/features/auth/domain/admin_repository.dart';
import 'package:mealmatrix/features/auth/domain/auth_validators.dart';
import 'package:mealmatrix/features/onboarding/data/onboarding_preferences.dart';

void main() {
  group('OnboardingPreferences', () {
    test('defaults to false, persists true, and resets cleanly', () async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final OnboardingPreferences prefs = OnboardingPreferences(store);

      expect(await prefs.isCompleted(), isFalse);
      await prefs.markCompleted();
      expect(await prefs.isCompleted(), isTrue);
      await prefs.reset();
      expect(await prefs.isCompleted(), isFalse);
    });
  });

  group('AuthValidators', () {
    test('validates full name, email, and country-specific mobile rules', () {
      expect(AuthValidators.validateFullName(''), isNotNull);
      expect(AuthValidators.validateFullName('A'), isNotNull);
      expect(AuthValidators.validateFullName('Priya Raman'), isNull);

      expect(AuthValidators.validateEmail(''), isNotNull);
      expect(AuthValidators.validateEmail('invalid-email'), isNotNull);
      expect(AuthValidators.validateEmail('admin@mealmatrix.app'), isNull);

      final CountryMobileRule india = CountryMobileRule.byDialCode('+91');
      expect(AuthValidators.validateMobile('1234567890', india), isNotNull);
      expect(AuthValidators.validateMobile('98765', india), isNotNull);
      expect(AuthValidators.validateMobile('9876543210', india), isNull);

      final CountryMobileRule sg = CountryMobileRule.byDialCode('+65');
      expect(AuthValidators.validateMobile('91234567', sg), isNull);
      expect(AuthValidators.validateMobile('9123456789', sg), isNotNull);
    });

    test('rejects weak/common passwords and mismatched confirmations', () {
      expect(AuthValidators.validatePassword(''), isNotNull);
      expect(AuthValidators.validatePassword('short1!'), isNotNull);
      expect(AuthValidators.validatePassword('Password123'), isNotNull);
      expect(AuthValidators.validatePassword('Admin@123'), isNotNull);
      expect(AuthValidators.validatePassword('Kitchen#2026!'), isNull);

      expect(
        AuthValidators.validateConfirmPassword('Mismatch#1', 'Kitchen#2026!'),
        isNotNull,
      );
      expect(
        AuthValidators.validateConfirmPassword('Kitchen#2026!', 'Kitchen#2026!'),
        isNull,
      );
    });
  });

  group('Pbkdf2PasswordHasher', () {
    test('hashes with unique salt and verifies accurately', () {
      final Pbkdf2PasswordHasher hasher =
          Pbkdf2PasswordHasher(iterations: 1000);
      final HashedSecret first = hasher.hash('Kitchen#2026!');
      final HashedSecret second = hasher.hash('Kitchen#2026!');

      expect(first.saltBase64, isNot(equals(second.saltBase64)));
      expect(first.hashBase64, isNot(equals(second.hashBase64)));
      expect(
        hasher.verify(
          plainText: 'Kitchen#2026!',
          hashBase64: first.hashBase64,
          saltBase64: first.saltBase64,
          iterations: first.iterations,
        ),
        isTrue,
      );
      expect(
        hasher.verify(
          plainText: 'Wrong#2026!',
          hashBase64: first.hashBase64,
          saltBase64: first.saltBase64,
          iterations: first.iterations,
        ),
        isFalse,
      );
    });
  });

  group('LocalAdminRepository', () {
    test('creates first admin securely and blocks duplicate registration',
        () async {
      final InMemoryKeyValueStore store = InMemoryKeyValueStore();
      final LocalAdminRepository repo = LocalAdminRepository(
        store: store,
        passwordHasher: Pbkdf2PasswordHasher(iterations: 1000),
      );

      expect(await repo.hasAdmin(), isFalse);

      final AdminRegistrationResult result = await repo.registerFirstAdmin(
        const RegisterAdminInput(
          fullName: 'Priya Raman',
          email: 'Priya@MealMatrix.app',
          countryCode: '+91',
          mobileNumber: '9876543210',
          password: 'Kitchen#2026!',
          acceptedTerms: true,
        ),
      );

      expect(await repo.hasAdmin(), isTrue);
      expect(await repo.countAdmins(), 1);
      expect(result.account.email, 'priya@mealmatrix.app');
      expect(result.account.passwordHash, isNot(contains('Kitchen#2026!')));
      expect(result.account.toString(), contains('[REDACTED]'));
      expect(result.oneTimeRecoveryCode.length, 14); // XXXX-XXXX-XXXX

      await expectLater(
        () => repo.registerFirstAdmin(
          const RegisterAdminInput(
            fullName: 'Second Admin',
            email: 'other@mealmatrix.app',
            countryCode: '+91',
            mobileNumber: '9876543211',
            password: 'Another#2026!',
            acceptedTerms: true,
          ),
        ),
        throwsA(
          isA<AdminAuthException>().having(
            (e) => e.code,
            'code',
            AdminAuthErrorCode.adminAlreadyExists,
          ),
        ),
      );
    });
  });
}
