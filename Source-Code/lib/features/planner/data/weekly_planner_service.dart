import 'dart:math';
import '../../../core/database/database_driver.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/database/repositories/entity_repositories.dart';
import '../../preferences/domain/ingredient_safety_service.dart';

/// Hydrated planned meal joining its recipe and allergy-check result.
class PlannedMealView {
  const PlannedMealView({
    required this.meal,
    required this.recipe,
    required this.safety,
  });

  final Meal meal;
  final Recipe recipe;
  final SafetyCheckResult safety;
}

/// Manages weekly plans, meal assignment/replacement, completion & MealHistory.
class WeeklyPlannerService {
  WeeklyPlannerService(
    this._db, {
    IngredientSafetyService? safetyService,
    DateTime Function()? clock,
    Random? random,
  })  : _safety = safetyService ?? const IngredientSafetyService(),
        _clock = clock ?? DateTime.now,
        _random = random ?? Random.secure();

  final MealMatrixDatabaseService _db;
  final IngredientSafetyService _safety;
  final DateTime Function() _clock;
  final Random _random;

  String _nowIso() => _clock().toUtc().toIso8601String();

  String _newId(String prefix) {
    final List<int> bytes = List<int>.generate(6, (_) => _random.nextInt(256));
    return '$prefix-${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
  }

  /// Normalizes any date to the Monday of its week (`YYYY-MM-DD`).
  static DateTime mondayOf(DateTime date) {
    final DateTime d = DateTime(date.year, date.month, date.day);
    return d.subtract(Duration(days: d.weekday - DateTime.monday));
  }

  static String formatIsoDate(DateTime date) {
    final String y = date.year.toString().padLeft(4, '0');
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<WeeklyPlan> getOrCreateWeeklyPlan({
    required String familyId,
    required DateTime weekDate,
    int budgetLimitMinor = 0,
  }) async {
    final DateTime monday = mondayOf(weekDate);
    final String startIso = formatIsoDate(monday);
    final List<WeeklyPlan> existing = await _db.weeklyPlans.list(
      query: DatabaseQuery(
        equals: <String, Object?>{
          'family_id': familyId,
          'week_start_date': startIso,
        },
      ),
    );
    if (existing.isNotEmpty) return existing.first;

    final String now = _nowIso();
    return _db.weeklyPlans.create(
      WeeklyPlan(
        id: _newId('pln'),
        familyId: familyId,
        weekStartDate: startIso,
        title: 'Week of $startIso',
        budgetLimitMinor: budgetLimitMinor,
        status: 'active',
        createdAtIso: now,
        updatedAtIso: now,
      ),
    );
  }

  Future<List<PlannedMealView>> loadMealsForPlan({
    required String weeklyPlanId,
    required String familyId,
  }) async {
    final List<Meal> meals =
        await _db.meals.findByField('weekly_plan_id', weeklyPlanId);
    final List<FamilyMember> members =
        await _db.members.findByField('family_id', familyId);
    final Map<String, String> namesById = <String, String>{
      for (final FamilyMember m in members) m.id: m.name,
    };
    final List<Allergy> familyAllergies = <Allergy>[];
    for (final FamilyMember m in members.where((m) => m.isActive)) {
      familyAllergies.addAll(
        await _db.allergies.findByField('member_id', m.id),
      );
    }

    final List<PlannedMealView> views = <PlannedMealView>[];
    for (final Meal meal in meals) {
      final Recipe? recipe = await _db.recipes.getById(meal.recipeId);
      if (recipe == null) continue;
      final List<RecipeIngredient> links =
          await _db.recipeIngredients.findByField('recipe_id', recipe.id);
      final List<Ingredient> ings = <Ingredient>[];
      for (final RecipeIngredient link in links) {
        final Ingredient? ing = await _db.ingredients.getById(link.ingredientId);
        if (ing != null) ings.add(ing);
      }
      final SafetyCheckResult safety = _safety.checkRecipe(
        recipe: recipe,
        recipeIngredients: ings,
        familyAllergies: familyAllergies,
        memberNamesById: namesById,
      );
      views.add(PlannedMealView(meal: meal, recipe: recipe, safety: safety));
    }
    return views;
  }

  /// Assigns or replaces a single slot AFTER enforcing allergy safety.
  Future<Meal> assignOrReplaceMeal({
    required WeeklyPlan plan,
    required int dayIndex,
    required String mealSlot,
    required Recipe recipe,
    required int servings,
    String dayType = 'regular',
    bool isLocked = false,
  }) async {
    // Hard allergy safety check — NEVER bypassed.
    final List<FamilyMember> members =
        await _db.members.findByField('family_id', plan.familyId);
    final Map<String, String> namesById = <String, String>{
      for (final FamilyMember m in members) m.id: m.name,
    };
    final List<Allergy> familyAllergies = <Allergy>[];
    for (final FamilyMember m in members.where((m) => m.isActive)) {
      familyAllergies.addAll(
        await _db.allergies.findByField('member_id', m.id),
      );
    }
    final List<RecipeIngredient> links =
        await _db.recipeIngredients.findByField('recipe_id', recipe.id);
    final List<Ingredient> ings = <Ingredient>[];
    for (final RecipeIngredient link in links) {
      final Ingredient? ing = await _db.ingredients.getById(link.ingredientId);
      if (ing != null) ings.add(ing);
    }
    final SafetyCheckResult safety = _safety.checkRecipe(
      recipe: recipe,
      recipeIngredients: ings,
      familyAllergies: familyAllergies,
      memberNamesById: namesById,
    );
    if (safety.isBlocked) {
      throw MealMatrixDbException(
        DbErrorCode.validationFailed,
        safety.reason,
      );
    }

    final DateTime start = DateTime.parse(plan.weekStartDate);
    final String mealDate = formatIsoDate(start.add(Duration(days: dayIndex)));
    final String now = _nowIso();

    final List<Meal> existing = await _db.meals.list(
      query: DatabaseQuery(
        equals: <String, Object?>{
          'weekly_plan_id': plan.id,
          'day_index': dayIndex,
          'meal_slot': mealSlot,
        },
      ),
    );

    if (existing.isNotEmpty) {
      final Meal current = existing.first;
      return _db.meals.update(
        Meal(
          id: current.id,
          weeklyPlanId: plan.id,
          dayIndex: dayIndex,
          mealDate: mealDate,
          mealSlot: mealSlot,
          recipeId: recipe.id,
          servings: servings < 1 ? 1 : servings,
          dayType: dayType,
          isLocked: isLocked,
          isCompleted: current.isCompleted,
          createdAtIso: current.createdAtIso,
          updatedAtIso: now,
        ),
      );
    }

    return _db.meals.create(
      Meal(
        id: _newId('meal'),
        weeklyPlanId: plan.id,
        dayIndex: dayIndex,
        mealDate: mealDate,
        mealSlot: mealSlot,
        recipeId: recipe.id,
        servings: servings < 1 ? 1 : servings,
        dayType: dayType,
        isLocked: isLocked,
        createdAtIso: now,
        updatedAtIso: now,
      ),
    );
  }

  Future<bool> removeMeal(String mealId) => _db.meals.delete(mealId);

  /// Marks a meal completed and appends an immutable entry in [MealHistory].
  Future<Meal> markCompleted({
    required Meal meal,
    required String familyId,
    int? rating,
  }) async {
    final String now = _nowIso();
    return _db.driver.runTransaction<Meal>((_) async {
      final Meal updated = await _db.meals.update(
        Meal(
          id: meal.id,
          weeklyPlanId: meal.weeklyPlanId,
          dayIndex: meal.dayIndex,
          mealDate: meal.mealDate,
          mealSlot: meal.mealSlot,
          recipeId: meal.recipeId,
          servings: meal.servings,
          dayType: meal.dayType,
          isLocked: meal.isLocked,
          isCompleted: true,
          createdAtIso: meal.createdAtIso,
          updatedAtIso: now,
        ),
      );
      await _db.mealHistory.create(
        MealHistory(
          id: _newId('hst'),
          familyId: familyId,
          recipeId: meal.recipeId,
          cookedDate: meal.mealDate,
          mealSlot: meal.mealSlot,
          servingsCooked: meal.servings,
          rating: rating,
          createdAtIso: now,
          updatedAtIso: now,
        ),
      );
      return updated;
    });
  }
}
