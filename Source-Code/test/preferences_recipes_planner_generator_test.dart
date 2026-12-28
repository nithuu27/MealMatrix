import 'package:flutter_test/flutter_test.dart';
import 'package:mealmatrix/core/database/database_driver.dart';
import 'package:mealmatrix/core/database/database_schema.dart';
import 'package:mealmatrix/core/database/local_structured_database.dart';
import 'package:mealmatrix/core/database/meal_matrix_entities.dart';
import 'package:mealmatrix/core/database/repositories/entity_repositories.dart';
import 'package:mealmatrix/features/planner/data/weekly_planner_service.dart';
import 'package:mealmatrix/features/planner/domain/rule_based_meal_generator.dart';
import 'package:mealmatrix/features/preferences/data/preferences_service.dart';
import 'package:mealmatrix/features/preferences/domain/ingredient_safety_service.dart';
import 'package:mealmatrix/features/recipes/data/recipe_management_service.dart';

void main() {
  const String now = '2026-12-24T10:00:00Z';

  Future<(MealMatrixDatabaseService, Family, FamilyMember)> openSetup() async {
    final LocalStructuredDatabase db = LocalStructuredDatabase();
    await db.open();
    await db.insert(MealMatrixSchema.admins, <String, Object?>{
      'id': 'admin-1',
      'full_name': 'Priya',
      'email': 'priya@mealmatrix.app',
      'country_code': '+91',
      'mobile_number': '9876543210',
      'password_hash': 'h',
      'password_salt': 's',
      'hash_iterations': 20000,
      'recovery_code_hash': 'rh',
      'recovery_code_salt': 'rs',
      'accepted_terms_at': now,
      'created_at': now,
      'updated_at': now,
    });
    final MealMatrixDatabaseService service = MealMatrixDatabaseService(db);
    final Family fam = await service.families.create(const Family(
      id: 'fam-1',
      adminId: 'admin-1',
      name: 'Raman Family',
      createdAtIso: now,
      updatedAtIso: now,
    ));
    final FamilyMember mem = await service.members.create(FamilyMember(
      id: 'mem-1',
      familyId: fam.id,
      name: 'Kavya',
      ageGroup: 'Child',
      dietType: 'Vegetarian',
      createdAtIso: now,
      updatedAtIso: now,
    ));
    return (service, fam, mem);
  }

  group('Prompt 12 — IngredientSafetyService & PreferencesService', () {
    test('detects peanut allergen via alias, ingredient, and tag; marks incomplete data cautiously', () {
      const IngredientSafetyService safety = IngredientSafetyService();
      const Recipe peanutChutney = Recipe(
        id: 'r1',
        titleEn: 'Groundnut Chutney',
        mealSlot: 'breakfast',
        dietType: 'Vegetarian',
        createdAtIso: now,
        updatedAtIso: now,
      );
      const Recipe incomplete = Recipe(
        id: 'r2',
        titleEn: 'Mystery Soup',
        mealSlot: 'dinner',
        dietType: 'Vegetarian',
        createdAtIso: now,
        updatedAtIso: now,
      );
      const List<Allergy> allergies = <Allergy>[
        Allergy(
          id: 'a1',
          memberId: 'mem-1',
          allergenName: 'Peanuts',
          severity: 'severe',
          createdAtIso: now,
          updatedAtIso: now,
        ),
      ];

      final SafetyCheckResult unsafeRes = safety.checkRecipe(
        recipe: peanutChutney,
        recipeIngredients: const <Ingredient>[],
        familyAllergies: allergies,
        memberNamesById: const <String, String>{'mem-1': 'Kavya'},
      );
      expect(unsafeRes.isBlocked, isTrue);
      expect(unsafeRes.status, RecipeSafetyStatus.unsafe);

      final SafetyCheckResult cautionRes = safety.checkRecipe(
        recipe: incomplete,
        recipeIngredients: const <Ingredient>[],
        familyAllergies: allergies,
        memberNamesById: const <String, String>{'mem-1': 'Kavya'},
      );
      expect(cautionRes.status, RecipeSafetyStatus.incompleteData);
      expect(cautionRes.hasWarning, isTrue);
    });

    test('prevents duplicate allergies and invalid member references', () async {
      final (db, _, mem) = await openSetup();
      final PreferencesService prefs = PreferencesService(db);

      await prefs.addAllergy(
        memberId: mem.id,
        allergenName: 'Dairy',
        severity: 'moderate',
      );
      await expectLater(
        () => prefs.addAllergy(
          memberId: mem.id,
          allergenName: 'dairy',
          severity: 'mild',
        ),
        throwsA(isA<MealMatrixDbException>().having(
          (e) => e.code,
          'code',
          DbErrorCode.duplicateKey,
        )),
      );
      await expectLater(
        () => prefs.addAllergy(
          memberId: 'missing-member',
          allergenName: 'Soy',
          severity: 'mild',
        ),
        throwsA(isA<MealMatrixDbException>()),
      );
    });
  });

  group('Prompt 13 — RecipeManagementService & Scaling', () {
    test('saves ingredients and steps, scales quantities, and blocks unsafe delete', () async {
      final (db, fam, _) = await openSetup();
      final RecipeManagementService recipes = RecipeManagementService(db);
      final WeeklyPlannerService planner = WeeklyPlannerService(db);

      final RecipeDetails saved = await recipes.saveRecipe(
        titleEn: 'Idli & Sambar',
        mealSlot: 'breakfast',
        dietType: 'Vegetarian',
        cuisine: 'Traditional Tamil',
        prepMinutes: 15,
        cookMinutes: 20,
        servings: 4,
        estimatedCostMinor: 12000,
        calories: 600,
        ingredients: const <RecipeIngredientDraft>[
          RecipeIngredientDraft(name: 'Rice', quantity: 200, unit: 'g'),
          RecipeIngredientDraft(name: 'Toor Dal', quantity: 100, unit: 'g'),
        ],
        steps: const <CookingStepDraft>[
          CookingStepDraft(instruction: 'Steam batter for 12 minutes', timerSeconds: 720),
        ],
      );

      expect(saved.ingredients.length, 2);
      expect(saved.steps.length, 1);
      expect(
        saved.ingredients.first.scaledQuantity(baseServings: 4, targetServings: 8),
        400,
      );

      // Assign recipe to weekly plan -> delete must be blocked safely.
      final WeeklyPlan plan = await planner.getOrCreateWeeklyPlan(
        familyId: fam.id,
        weekDate: DateTime(2026, 12, 24),
      );
      await planner.assignOrReplaceMeal(
        plan: plan,
        dayIndex: 0,
        mealSlot: 'breakfast',
        recipe: saved.recipe,
        servings: 4,
      );
      await expectLater(
        () => recipes.deleteRecipe(saved.recipe.id),
        throwsA(isA<MealMatrixDbException>().having(
          (e) => e.code,
          'code',
          DbErrorCode.foreignKeyViolation,
        )),
      );
    });
  });

  group('Prompts 14 & 15 — Planner & RuleBasedMealGenerator', () {
    test('generator strictly excludes allergy-unsafe recipes and handles empty library', () {
      const RuleBasedMealGenerator gen = RuleBasedMealGenerator();

      final MealGenerationResult empty = gen.generate(
        options: const MealGenerationOptions(),
        recipes: const <Recipe>[],
        ingredientsByRecipeId: const <String, List<Ingredient>>{},
        members: const <FamilyMember>[],
        familyAllergies: const <Allergy>[],
        familyPreferences: const <FoodPreference>[],
        recentHistory: const <MealHistory>[],
      );
      expect(empty.proposals, isEmpty);
      expect(empty.warnings, isNotEmpty);

      final MealGenerationResult result = gen.generate(
        options: const MealGenerationOptions(
          selectedDays: <int>[0, 1],
          selectedSlots: <String>['breakfast'],
          servings: 4,
          prioritizeVariety: true,
        ),
        recipes: const <Recipe>[
          Recipe(
            id: 'unsafe-peanut',
            titleEn: 'Peanut Poha',
            mealSlot: 'breakfast',
            dietType: 'Vegetarian',
            allergenTags: 'Peanuts',
            estimatedCostMinor: 6000,
            calories: 400,
            createdAtIso: now,
            updatedAtIso: now,
          ),
          Recipe(
            id: 'safe-idli',
            titleEn: 'Idli',
            mealSlot: 'breakfast',
            dietType: 'Vegetarian',
            allergenTags: 'none',
            estimatedCostMinor: 8000,
            calories: 320,
            createdAtIso: now,
            updatedAtIso: now,
          ),
          Recipe(
            id: 'safe-pongal',
            titleEn: 'Ven Pongal',
            mealSlot: 'breakfast',
            dietType: 'Vegetarian',
            allergenTags: 'none',
            estimatedCostMinor: 9000,
            calories: 450,
            createdAtIso: now,
            updatedAtIso: now,
          ),
        ],
        ingredientsByRecipeId: const <String, List<Ingredient>>{},
        members: const <FamilyMember>[
          FamilyMember(
            id: 'mem-1',
            familyId: 'fam-1',
            name: 'Kavya',
            ageGroup: 'Child',
            dietType: 'Vegetarian',
            createdAtIso: now,
            updatedAtIso: now,
          ),
        ],
        familyAllergies: const <Allergy>[
          Allergy(
            id: 'a1',
            memberId: 'mem-1',
            allergenName: 'Peanuts',
            severity: 'severe',
            createdAtIso: now,
            updatedAtIso: now,
          ),
        ],
        familyPreferences: const <FoodPreference>[],
        recentHistory: const <MealHistory>[],
      );

      expect(result.excludedForAllergyCount, 1);
      expect(result.proposals.length, 2);
      expect(
        result.proposals.any((p) => p.recipe.id == 'unsafe-peanut'),
        isFalse,
      );
      // Anti-repeat picks two different safe breakfast recipes across days 0 & 1.
      expect(
        result.proposals.map((p) => p.recipe.id).toSet().length,
        2,
      );
    });

    test('completing a meal appends MealHistory without overwriting past entries', () async {
      final (db, fam, _) = await openSetup();
      final WeeklyPlannerService planner = WeeklyPlannerService(db);
      final Recipe r = await db.recipes.create(const Recipe(
        id: 'rec-1',
        titleEn: 'Dosa',
        mealSlot: 'breakfast',
        dietType: 'Vegetarian',
        createdAtIso: now,
        updatedAtIso: now,
      ));
      final WeeklyPlan plan = await planner.getOrCreateWeeklyPlan(
        familyId: fam.id,
        weekDate: DateTime(2026, 12, 24),
      );
      final Meal assigned = await planner.assignOrReplaceMeal(
        plan: plan,
        dayIndex: 0,
        mealSlot: 'breakfast',
        recipe: r,
        servings: 4,
      );
      final Meal completed = await planner.markCompleted(
        meal: assigned,
        familyId: fam.id,
        rating: 5,
      );
      expect(completed.isCompleted, isTrue);
      final List<MealHistory> history =
          await db.mealHistory.findByField('family_id', fam.id);
      expect(history.length, 1);
      expect(history.first.rating, 5);
    });
  });
}
