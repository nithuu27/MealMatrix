import 'package:flutter_test/flutter_test.dart';
import 'package:mealmatrix/core/database/database_driver.dart';
import 'package:mealmatrix/core/database/database_schema.dart';
import 'package:mealmatrix/core/database/local_structured_database.dart';
import 'package:mealmatrix/core/database/meal_matrix_entities.dart';
import 'package:mealmatrix/core/database/repositories/entity_repositories.dart';
import 'package:mealmatrix/features/dashboard/domain/dashboard_summary.dart';
import 'package:mealmatrix/features/family/data/family_management_service.dart';

void main() {
  const String now = '2026-12-24T10:00:00Z';

  Future<MealMatrixDatabaseService> openSeeded() async {
    final LocalStructuredDatabase db = LocalStructuredDatabase();
    await db.open();
    await db.insert(MealMatrixSchema.admins, <String, Object?>{
      'id': 'admin-1',
      'full_name': 'Priya Raman',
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
    return MealMatrixDatabaseService(db);
  }

  test('FamilyManagementService handles CRUD, duplicate guard & isolated delete',
      () async {
    final MealMatrixDatabaseService db = await openSeeded();
    final FamilyManagementService famService = FamilyManagementService(db);

    final Family fam = await famService.createFamily(
      adminId: 'admin-1',
      name: 'Raman Family',
      expectedMembers: 4,
      region: 'Coimbatore',
    );
    expect(fam.familyCode, startsWith('MM-'));

    // Duplicate family name rejected.
    await expectLater(
      () => famService.createFamily(adminId: 'admin-1', name: 'raman family'),
      throwsA(isA<MealMatrixDbException>().having(
        (e) => e.code,
        'code',
        DbErrorCode.duplicateKey,
      )),
    );

    final FamilyMemberDetails m1 = await famService.saveMember(
      familyId: fam.id,
      name: 'Arun',
      relationship: 'Father',
      ageGroup: 'Adult',
      dietType: 'Vegetarian',
      likedFoods: const <String>['Dosa', 'Pongal'],
      dislikedIngredients: const <String>['Bitter gourd'],
      allergies: const <({String name, String severity})>[
        (name: 'Peanut', severity: 'severe'),
      ],
    );

    final Recipe r = await db.recipes.create(const Recipe(
      id: 'rec-keep',
      titleEn: 'Idli',
      mealSlot: 'breakfast',
      dietType: 'Vegetarian',
      calories: 320,
      proteinG: 10,
      createdAtIso: now,
      updatedAtIso: now,
    ));

    expect(await famService.deleteMember(m1.member.id), isTrue);
    // Unrelated recipe and family remain intact.
    expect(await db.recipes.getById(r.id), isNotNull);
    expect(await famService.getPrimaryFamily('admin-1'), isNotNull);
  });

  test('DashboardDataLoader computes real stats with zero fabricated values',
      () async {
    final MealMatrixDatabaseService db = await openSeeded();
    final FamilyManagementService famService = FamilyManagementService(db);
    final DashboardDataLoader loader = DashboardDataLoader(db);

    // Empty state.
    final DashboardSnapshot empty = await loader.load(
      adminId: 'admin-1',
      adminName: 'Priya Raman',
      now: DateTime(2026, 12, 24, 9, 0),
    );
    expect(empty.greeting, 'Good Morning!');
    expect(empty.members, isEmpty);
    expect(empty.todayPlannedCount, 0);
    expect(empty.budget.hasBudget, isFalse);

    // Populated state.
    final Family fam = await famService.createFamily(
      adminId: 'admin-1',
      name: 'Raman Family',
    );
    await famService.saveMember(
      familyId: fam.id,
      name: 'Kavya',
      relationship: 'Daughter',
      ageGroup: 'Child',
      dietType: 'Vegetarian',
      allergies: const <({String name, String severity})>[
        (name: 'Dairy', severity: 'moderate'),
      ],
    );
    await db.budgets.create(Budget(
      id: 'b-1',
      familyId: fam.id,
      periodType: 'monthly',
      periodStart: '2026-12-01',
      limitMinor: 1000000,
      actualSpendMinor: 250000,
      createdAtIso: now,
      updatedAtIso: now,
    ));

    final DashboardSnapshot populated = await loader.load(
      adminId: 'admin-1',
      adminName: 'Priya Raman',
      now: DateTime(2026, 12, 24, 14, 0),
    );
    expect(populated.greeting, 'Good Afternoon!');
    expect(populated.members.length, 1);
    expect(populated.totalAllergies, 1);
    expect(populated.budget.remainingMinor, 750000);
    expect(populated.budget.usageRatio, 0.25);
  });
}
