import 'package:flutter_test/flutter_test.dart';
import 'package:mealmatrix/core/database/backup_service.dart';
import 'package:mealmatrix/core/database/database_driver.dart';
import 'package:mealmatrix/core/database/database_schema.dart';
import 'package:mealmatrix/core/database/local_structured_database.dart';
import 'package:mealmatrix/core/database/meal_matrix_entities.dart';
import 'package:mealmatrix/core/database/repositories/entity_repositories.dart';
import 'package:mealmatrix/core/security/password_hasher.dart';
import 'package:mealmatrix/core/storage/key_value_store.dart';
import 'package:mealmatrix/features/auth/data/local_admin_repository.dart';
import 'package:mealmatrix/features/auth/data/local_session_store.dart';
import 'package:mealmatrix/features/auth/domain/admin_auth_service.dart';
import 'package:mealmatrix/features/auth/domain/admin_repository.dart';

void main() {
  group('AdminAuthService (Prompt 8)', () {
    late InMemoryKeyValueStore store;
    late LocalAdminRepository repo;
    late LocalAdminSessionStore sessionStore;
    late AdminAuthService auth;
    late AdminRegistrationResult created;

    setUp(() async {
      store = InMemoryKeyValueStore();
      final Pbkdf2PasswordHasher hasher =
          Pbkdf2PasswordHasher(iterations: 1000);
      repo = LocalAdminRepository(store: store, passwordHasher: hasher);
      sessionStore = LocalAdminSessionStore(store);
      auth = AdminAuthService(
        adminRepository: repo,
        sessionStore: sessionStore,
        passwordHasher: hasher,
      );
      created = await repo.registerFirstAdmin(
        const RegisterAdminInput(
          fullName: 'Priya Raman',
          email: 'priya@mealmatrix.app',
          countryCode: '+91',
          mobileNumber: '9876543210',
          password: 'Kitchen#2026!',
          acceptedTerms: true,
        ),
      );
    });

    test('valid login by email or mobile creates session and logout clears it',
        () async {
      final AdminSession s1 = await auth.login(
        const LoginInput(
          identifier: 'priya@mealmatrix.app',
          password: 'Kitchen#2026!',
          rememberMe: true,
        ),
      );
      expect(s1.adminId, created.account.id);
      expect(s1.toString(), contains('[REDACTED]'));
      expect(await auth.restoreActiveSession(), isNotNull);

      await auth.logout();
      expect(await auth.restoreActiveSession(), isNull);
      expect(await repo.hasAdmin(), isTrue); // Data preserved on logout.

      final AdminSession s2 = await auth.login(
        const LoginInput(
          identifier: '9876543210',
          password: 'Kitchen#2026!',
        ),
      );
      expect(s2.adminId, created.account.id);
    });

    test('invalid password and unknown user return generic error message',
        () async {
      await expectLater(
        () => auth.login(
          const LoginInput(
            identifier: 'priya@mealmatrix.app',
            password: 'WrongPassword#1',
          ),
        ),
        throwsA(
          isA<AdminAuthException>().having(
            (e) => e.message,
            'message',
            'Invalid email/mobile number or password.',
          ),
        ),
      );

      await expectLater(
        () => auth.login(
          const LoginInput(
            identifier: 'nobody@mealmatrix.app',
            password: 'WrongPassword#1',
          ),
        ),
        throwsA(
          isA<AdminAuthException>().having(
            (e) => e.message,
            'message',
            'Invalid email/mobile number or password.',
          ),
        ),
      );
    });

    test('offline recovery resets password and invalidates old recovery code',
        () async {
      final RecoveryResetResult reset = await auth.resetPasswordWithRecovery(
        RecoveryResetInput(
          identifier: 'priya@mealmatrix.app',
          recoveryCode: created.oneTimeRecoveryCode,
          newPassword: 'NewPlate#2027!',
        ),
      );
      expect(reset.newOneTimeRecoveryCode,
          isNot(equals(created.oneTimeRecoveryCode)));
      expect(await auth.restoreActiveSession(), isNull);

      // Old recovery code is rejected.
      await expectLater(
        () => auth.resetPasswordWithRecovery(
          RecoveryResetInput(
            identifier: 'priya@mealmatrix.app',
            recoveryCode: created.oneTimeRecoveryCode,
            newPassword: 'Third#2028!',
          ),
        ),
        throwsA(isA<AdminAuthException>()),
      );

      // New password succeeds.
      final AdminSession session = await auth.login(
        const LoginInput(
          identifier: 'priya@mealmatrix.app',
          password: 'NewPlate#2027!',
        ),
      );
      expect(session.adminId, created.account.id);
    });
  });

  group('LocalStructuredDatabase & Repositories (Prompt 9)', () {
    const String now = '2026-12-24T10:00:00Z';

    Future<LocalStructuredDatabase> openSeededDb() async {
      final LocalStructuredDatabase db = LocalStructuredDatabase();
      await db.open();
      await db.insert(MealMatrixSchema.admins, <String, Object?>{
        'id': 'admin-1',
        'full_name': 'Priya',
        'email': 'priya@mealmatrix.app',
        'country_code': '+91',
        'mobile_number': '9876543210',
        'password_hash': 'hash',
        'password_salt': 'salt',
        'hash_iterations': 20000,
        'recovery_code_hash': 'rhash',
        'recovery_code_salt': 'rsalt',
        'accepted_terms_at': now,
        'created_at': now,
        'updated_at': now,
      });
      return db;
    }

    test('supports CRUD, search, FK cascade, and duplicate prevention',
        () async {
      final LocalStructuredDatabase db = await openSeededDb();
      final MealMatrixDatabaseService service = MealMatrixDatabaseService(db);

      await service.families.create(const Family(
        id: 'fam-1',
        adminId: 'admin-1',
        name: 'Raman Family',
        createdAtIso: now,
        updatedAtIso: now,
      ));
      await service.members.create(const FamilyMember(
        id: 'mem-1',
        familyId: 'fam-1',
        name: 'Arun',
        ageGroup: 'adult',
        dietType: 'vegetarian',
        createdAtIso: now,
        updatedAtIso: now,
      ));
      await service.allergies.create(const Allergy(
        id: 'alg-1',
        memberId: 'mem-1',
        allergenName: 'Peanut',
        severity: 'severe',
        createdAtIso: now,
        updatedAtIso: now,
      ));

      // Duplicate allergy prevented.
      await expectLater(
        () => service.allergies.create(const Allergy(
          id: 'alg-2',
          memberId: 'mem-1',
          allergenName: 'peanut',
          severity: 'mild',
          createdAtIso: now,
          updatedAtIso: now,
        )),
        throwsA(isA<MealMatrixDbException>().having(
          (e) => e.code,
          'code',
          DbErrorCode.duplicateKey,
        )),
      );

      // Search recipes.
      await service.recipes.create(const Recipe(
        id: 'rec-1',
        titleEn: 'Idli & Sambar',
        titleTa: 'இட்லி சாம்பார்',
        mealSlot: 'breakfast',
        dietType: 'vegetarian',
        createdAtIso: now,
        updatedAtIso: now,
      ));
      expect((await service.searchRecipes('idli')).length, 1);

      // Cascade delete family -> member -> allergy.
      expect(await service.families.delete('fam-1'), isTrue);
      expect(await service.members.getById('mem-1'), isNull);
      expect(await service.allergies.getById('alg-1'), isNull);
    });

    test('runs migrations preserving records and protects backup overwrite',
        () async {
      final LocalStructuredDatabase db = await openSeededDb();
      final MealMatrixDatabaseService service = MealMatrixDatabaseService(db);

      await service.settings.create(const AppSetting(
        id: 'locale',
        value: 'en',
        createdAtIso: now,
        updatedAtIso: now,
      ));

      const int nextVersion = MealMatrixSchema.currentVersion + 1;
      await db.open(
        targetVersion: nextVersion,
        migrations: <DatabaseMigration>[
          DatabaseMigration(
            fromVersion: MealMatrixSchema.currentVersion,
            toVersion: nextVersion,
            description: 'Add default theme setting',
            migrate: (tx) async {
              await tx.insert(MealMatrixSchema.appSettings, <String, Object?>{
                'id': 'theme_mode',
                'value': 'system',
                'created_at': now,
                'updated_at': now,
              });
            },
          ),
        ],
      );

      expect(await db.getVersion(), nextVersion);
      expect((await service.settings.getById('locale'))?.value, 'en');
      expect((await service.settings.getById('theme_mode'))?.value, 'system');

      // Backup export & overwrite protection.
      await db.setVersion(MealMatrixSchema.currentVersion);
      final MealMatrixBackupService backup = MealMatrixBackupService(db);
      final String exported = await backup.exportToJson();

      await expectLater(
        () => backup.importFromJson(exported, confirmOverwrite: false),
        throwsA(isA<MealMatrixDbException>().having(
          (e) => e.code,
          'code',
          DbErrorCode.overwriteNotConfirmed,
        )),
      );

      await expectLater(
        () => backup.importFromJson('{"broken": true}', confirmOverwrite: true),
        throwsA(isA<MealMatrixDbException>().having(
          (e) => e.code,
          'code',
          DbErrorCode.corruptedBackup,
        )),
      );

      final BackupValidationResult restored =
          await backup.importFromJson(exported, confirmOverwrite: true);
      expect(restored.schemaVersion, MealMatrixSchema.currentVersion);
      expect(restored.tableRowCounts[MealMatrixSchema.admins], 1);
    });
  });
}
