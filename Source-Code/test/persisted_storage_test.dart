import 'package:flutter_test/flutter_test.dart';
import 'package:mealmatrix/core/database/database_driver.dart';
import 'package:mealmatrix/core/database/database_schema.dart';
import 'package:mealmatrix/core/database/meal_matrix_entities.dart';
import 'package:mealmatrix/core/database/persisted_local_structured_database.dart';
import 'package:mealmatrix/core/database/repositories/entity_repositories.dart';
import 'package:mealmatrix/core/storage/shared_preferences_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('SharedPreferencesKeyValueStore persists strings and bools', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferencesKeyValueStore store1 =
        await SharedPreferencesKeyValueStore.create();
    await store1.writeString('greeting', 'vanakkam');
    await store1.writeBool('onboarded', true);

    final SharedPreferencesKeyValueStore store2 =
        await SharedPreferencesKeyValueStore.create();
    expect(await store2.readString('greeting'), 'vanakkam');
    expect(await store2.readBool('onboarded'), isTrue);

    await store2.remove('greeting');
    expect(await store2.readString('greeting'), isNull);
  });

  test('PersistedLocalStructuredDatabase survives close/reopen and rolls back cleanly',
      () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferencesKeyValueStore store =
        await SharedPreferencesKeyValueStore.create();

    final PersistedLocalStructuredDatabase db1 =
        PersistedLocalStructuredDatabase(store: store);
    await db1.open();
    final MealMatrixDatabaseService svc1 = MealMatrixDatabaseService(db1);

    final String now = DateTime.now().toUtc().toIso8601String();
    await db1.insert(MealMatrixSchema.admins, <String, Object?>{
      'id': 'admin-1',
      'full_name': 'Priya Raman',
      'email': 'priya@mealmatrix.test',
      'country_code': '+91',
      'mobile_number': '9876543210',
      'password_hash': 'hashed',
      'password_salt': 'salted',
      'hash_iterations': 120000,
      'recovery_code_hash': 'rec-hash',
      'recovery_code_salt': 'rec-salt',
      'accepted_terms_at': now,
      'created_at': now,
      'updated_at': now,
    });
    final Family fam = await svc1.families.create(
      Family(
        id: 'fam-1',
        adminId: 'admin-1',
        name: 'Raman Family',
        createdAtIso: now,
        updatedAtIso: now,
      ),
    );
    await svc1.recipes.create(
      Recipe(
        id: 'rec-1',
        titleEn: 'Ven Pongal',
        mealSlot: 'breakfast',
        dietType: 'Vegetarian',
        cuisine: 'South Indian',
        prepMinutes: 10,
        cookMinutes: 20,
        servings: 4,
        createdAtIso: now,
        updatedAtIso: now,
      ),
    );

    // Failed transaction must roll back and NOT pollute persisted snapshot.
    await expectLater(
      () => db1.runTransaction<void>((tx) async {
        await tx.insert(MealMatrixSchema.families, <String, Object?>{
          'id': 'fam-rollback',
          'admin_id': 'admin-1',
          'name': 'Should Disappear',
          'currency_code': 'INR',
          'default_servings': 4,
          'created_at': now,
          'updated_at': now,
        });
        throw StateError('Simulated failure');
      }),
      throwsStateError,
    );

    await db1.close();

    // Reopen fresh instance from the same persistent store.
    final PersistedLocalStructuredDatabase db2 =
        PersistedLocalStructuredDatabase(store: store);
    await db2.open();
    final MealMatrixDatabaseService svc2 = MealMatrixDatabaseService(db2);

    final Family? loadedFam = await svc2.families.getById(fam.id);
    expect(loadedFam, isNotNull);
    expect(loadedFam!.name, 'Raman Family');
    expect(await svc2.families.getById('fam-rollback'), isNull);

    final Recipe? loadedRecipe = await svc2.recipes.getById('rec-1');
    expect(loadedRecipe?.titleEn, 'Ven Pongal');

    await db2.close();
  });

  test('PersistedLocalStructuredDatabase rejects invalid foreign key', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final SharedPreferencesKeyValueStore store =
        await SharedPreferencesKeyValueStore.create();
    final PersistedLocalStructuredDatabase db =
        PersistedLocalStructuredDatabase(store: store);
    await db.open();

    await expectLater(
      () => db.insert(MealMatrixSchema.familyMembers, <String, Object?>{
        'id': 'mem-1',
        'family_id': 'missing-family',
        'display_name': 'Ghost',
        'relationship': 'Member',
        'created_at': '2026-12-27T00:00:00Z',
        'updated_at': '2026-12-27T00:00:00Z',
      }),
      throwsA(isA<MealMatrixDbException>().having(
        (e) => e.code,
        'code',
        DbErrorCode.foreignKeyViolation,
      )),
    );
    await db.close();
  });
}
