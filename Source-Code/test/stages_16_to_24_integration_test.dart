import 'package:flutter_test/flutter_test.dart';
import 'package:mealmatrix/core/database/database_schema.dart';
import 'package:mealmatrix/core/database/local_structured_database.dart';
import 'package:mealmatrix/core/database/meal_matrix_entities.dart';
import 'package:mealmatrix/core/database/repositories/entity_repositories.dart';
import 'package:mealmatrix/core/localization/app_strings.dart';
import 'package:mealmatrix/features/budget/data/budget_service.dart';
import 'package:mealmatrix/features/cooking/domain/cooking_timer_controller.dart';
import 'package:mealmatrix/features/engagement/data/notification_center_service.dart';
import 'package:mealmatrix/features/festivals/data/festival_fasting_service.dart';
import 'package:mealmatrix/features/nutrition/domain/nutrition_service.dart';
import 'package:mealmatrix/features/planner/data/weekly_planner_service.dart';
import 'package:mealmatrix/features/recipes/data/recipe_management_service.dart';
import 'package:mealmatrix/features/shopping/domain/shopping_list_service.dart';
import 'package:mealmatrix/features/waste/data/leftover_service.dart';

void main() {
  const String now = '2026-12-24T10:00:00Z';

  Future<(MealMatrixDatabaseService, Family)> openSetup() async {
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
    return (service, fam);
  }

  test('Stage 16 — Festivals seed idempotently and fasting overrides day type', () async {
    final (db, fam) = await openSetup();
    final FestivalFastingService ff = FestivalFastingService(db);

    await ff.seedDefaultFestivalsIfEmpty(familyId: fam.id, year: 2026);
    await ff.seedDefaultFestivalsIfEmpty(familyId: fam.id, year: 2026);
    final List<Festival> fests = await ff.listFestivals(fam.id);
    expect(fests.length, FestivalPreset.defaults.length);

    await ff.saveFastingDay(
      familyId: fam.id,
      fastDateIso: '2026-12-25',
      ruleType: 'sattvic',
    );
    final Map<int, String> types = await ff.resolveDayTypesForWeek(
      familyId: fam.id,
      weekStartIso: '2026-12-21',
    );
    // 2026-12-25 is index 4 (Friday) -> fasting takes precedence over Christmas.
    expect(types[4], 'fasting');
  });

  test('Stage 17 — Nutrition scales by servings and omits missing recipes honestly', () {
    const NutritionService service = NutritionService();
    final WeeklyNutritionReport report = service.buildWeeklyReport(
      weekMeals: const <Meal>[
        Meal(
          id: 'm1',
          weeklyPlanId: 'p1',
          dayIndex: 0,
          mealDate: '2026-12-21',
          mealSlot: 'breakfast',
          recipeId: 'r-with',
          servings: 8, // 2x base servings (4)
          createdAtIso: now,
          updatedAtIso: now,
        ),
        Meal(
          id: 'm2',
          weeklyPlanId: 'p1',
          dayIndex: 1,
          mealDate: '2026-12-22',
          mealSlot: 'lunch',
          recipeId: 'r-missing',
          servings: 4,
          createdAtIso: now,
          updatedAtIso: now,
        ),
      ],
      recipesById: const <String, Recipe>{
        'r-with': Recipe(
          id: 'r-with',
          titleEn: 'Pongal',
          mealSlot: 'breakfast',
          dietType: 'Vegetarian',
          servings: 4,
          calories: 400,
          proteinG: 12,
          createdAtIso: now,
          updatedAtIso: now,
        ),
        'r-missing': Recipe(
          id: 'r-missing',
          titleEn: 'Custom Curry',
          mealSlot: 'lunch',
          dietType: 'Vegetarian',
          servings: 4,
          createdAtIso: now,
          updatedAtIso: now,
        ),
      },
    );

    expect(report.weeklyTotals.calories, 800);
    expect(report.weeklyTotals.proteinG, 24);
    expect(report.weeklyTotals.mealsWithData, 1);
    expect(report.daysWithData, 1);
    expect(report.averageDailyCalories, 800);
  });

  test('Stage 18 — Shopping merges compatible units, subtracts pantry & preserves manual items', () async {
    final (db, fam) = await openSetup();
    final RecipeManagementService recipes = RecipeManagementService(db);
    final WeeklyPlannerService planner = WeeklyPlannerService(db);
    final ShoppingListService shopping = ShoppingListService(db);

    final RecipeDetails r1 = await recipes.saveRecipe(
      titleEn: 'Idli',
      mealSlot: 'breakfast',
      dietType: 'Vegetarian',
      cuisine: 'Tamil',
      prepMinutes: 10,
      cookMinutes: 15,
      servings: 4,
      ingredients: const <RecipeIngredientDraft>[
        RecipeIngredientDraft(name: 'Rice', quantity: 500, unit: 'g', category: 'grains'),
      ],
    );
    final RecipeDetails r2 = await recipes.saveRecipe(
      titleEn: 'Lemon Rice',
      mealSlot: 'lunch',
      dietType: 'Vegetarian',
      cuisine: 'Tamil',
      prepMinutes: 10,
      cookMinutes: 15,
      servings: 4,
      ingredients: const <RecipeIngredientDraft>[
        RecipeIngredientDraft(name: 'Rice', quantity: 1, unit: 'kg', category: 'grains'),
      ],
    );

    final WeeklyPlan plan = await planner.getOrCreateWeeklyPlan(
      familyId: fam.id,
      weekDate: DateTime(2026, 12, 24),
    );
    await planner.assignOrReplaceMeal(
      plan: plan,
      dayIndex: 0,
      mealSlot: 'breakfast',
      recipe: r1.recipe,
      servings: 4,
    );
    await planner.assignOrReplaceMeal(
      plan: plan,
      dayIndex: 0,
      mealSlot: 'lunch',
      recipe: r2.recipe,
      servings: 4,
    );

    // 500g in pantry -> total needed 1500g - 500g = 1 kg.
    await shopping.savePantry(const <PantryEntry>[
      PantryEntry(name: 'Rice', quantity: 500, unit: 'g'),
    ]);
    final ShoppingItem manual = await shopping.addManualItem(
      weeklyPlanId: plan.id,
      name: 'Coriander',
      quantity: 1,
      unit: 'bunch',
      category: 'produce',
    );
    await shopping.togglePurchased(manual, true);

    final List<ShoppingItem> generated = await shopping.generateForWeeklyPlan(plan.id);
    final ShoppingItem rice = generated.firstWhere((i) => i.name == 'Rice');
    expect(rice.quantity, 1);
    expect(rice.unit, 'kg');
    expect(generated.any((i) => i.id == manual.id && i.isChecked), isTrue);
  });

  test('Stage 19 — Budget tracks actual expenses separately and triggers alerts', () async {
    final (db, fam) = await openSetup();
    final BudgetService budget = BudgetService(db);

    await budget.setBudget(
      familyId: fam.id,
      periodType: 'monthly',
      periodStartIso: '2026-12-01',
      limitMinor: 100000,
    );
    await budget.addExpense(
      familyId: fam.id,
      amountMinor: 90000,
      category: 'produce',
      purchaseDateIso: '2026-12-24',
      description: 'Weekly market',
    );
    final BudgetReport approaching = await budget.loadReport(familyId: fam.id);
    expect(approaching.alertLevel, BudgetAlertLevel.approaching);
    expect(approaching.remainingMinor, 10000);

    await budget.addExpense(
      familyId: fam.id,
      amountMinor: 20000,
      category: 'dairy',
      purchaseDateIso: '2026-12-24',
      description: 'Milk & curd',
    );
    final BudgetReport exceeded = await budget.loadReport(familyId: fam.id);
    expect(exceeded.alertLevel, BudgetAlertLevel.exceeded);
  });

  test('Stage 20 — Cooking timer uses target UTC timestamp for pause/resume accuracy', () {
    DateTime fakeNow = DateTime.utc(2026, 12, 24, 10, 0, 0);
    final CookingTimerController ctrl =
        CookingTimerController(clock: () => fakeNow);

    ctrl.ensureTimer(
      id: 't1',
      label: 'Steam Idli',
      duration: const Duration(minutes: 10),
    );
    ctrl.start('t1');
    fakeNow = fakeNow.add(const Duration(minutes: 3));
    expect(ctrl.getById('t1')!.remainingAt(fakeNow), const Duration(minutes: 7));
    ctrl.pause('t1');
    fakeNow = fakeNow.add(const Duration(minutes: 5));
    expect(ctrl.getById('t1')!.remainingAt(fakeNow), const Duration(minutes: 7));
    ctrl.start('t1');
    fakeNow = fakeNow.add(const Duration(minutes: 8));
    ctrl.sync();
    expect(ctrl.getById('t1')!.isCompleted, isTrue);
    ctrl.dispose();
  });

  test('Stages 21-23 — Leftover tracking, notification dedupe & EN/TA strings', () async {
    final (db, fam) = await openSetup();
    final LeftoverService leftovers = LeftoverService(
      db,
      clock: () => DateTime(2026, 12, 24),
    );
    final LeftoverItem item = await leftovers.addLeftover(
      familyId: fam.id,
      dishName: 'Sambar',
      quantityLabel: '2 bowls',
      preparedDateIso: '2026-12-24',
      storageLocation: 'Fridge',
      useByDateIso: '2026-12-25',
    );
    expect((await leftovers.summarize(fam.id)).expiringSoonCount, 1);
    await leftovers.updateStatus(item.id, 'used');
    expect((await leftovers.summarize(fam.id)).usedCount, 1);

    final NotificationCenterService notif = NotificationCenterService(db);
    const AppReminder rem = AppReminder(
      dedupeKey: 'pongal-2026',
      category: ReminderCategory.festivals,
      title: 'Pongal Soon',
      body: 'Review your menu.',
      createdAtIso: now,
    );
    expect(await notif.publish(rem), isTrue);
    expect(await notif.publish(rem), isFalse); // Deduplicated.

    expect(const AppStrings(AppLanguage.en).navHome, 'Home');
    expect(const AppStrings(AppLanguage.ta).navHome, 'முகப்பு');
  });
}
