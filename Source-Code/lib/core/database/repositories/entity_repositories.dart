import '../database_driver.dart';
import '../database_schema.dart';
import '../meal_matrix_entities.dart';

/// Reusable CRUD + search/filter/sort repository contract.
abstract interface class CrudRepository<T extends MealMatrixEntity> {
  Future<T> create(T entity);
  Future<T?> getById(String id);
  Future<List<T>> list({DatabaseQuery query = const DatabaseQuery()});
  Future<T> update(T entity);
  Future<bool> delete(String id);
  Future<List<T>> findByField(String field, Object? value);
}

/// Shared validated repository implementation backed by any [DatabaseDriver].
class DatabaseCrudRepository<T extends MealMatrixEntity>
    implements CrudRepository<T> {
  DatabaseCrudRepository({
    required DatabaseDriver driver,
    required this.tableName,
    required T Function(Map<String, Object?> map) fromMap,
  })  : _driver = driver,
        _fromMap = fromMap;

  final DatabaseDriver _driver;
  final String tableName;
  final T Function(Map<String, Object?> map) _fromMap;

  @override
  Future<T> create(T entity) async {
    entity.validate();
    final Map<String, Object?> saved =
        await _driver.insert(tableName, entity.toMap());
    return _fromMap(saved);
  }

  @override
  Future<T?> getById(String id) async {
    final Map<String, Object?>? row = await _driver.findById(tableName, id);
    return row == null ? null : _fromMap(row);
  }

  @override
  Future<List<T>> list({DatabaseQuery query = const DatabaseQuery()}) async {
    final List<Map<String, Object?>> rows =
        await _driver.query(tableName, query: query);
    return rows.map(_fromMap).toList(growable: false);
  }

  @override
  Future<T> update(T entity) async {
    entity.validate();
    final Map<String, Object?> updated =
        await _driver.update(tableName, entity.id, entity.toMap());
    return _fromMap(updated);
  }

  @override
  Future<bool> delete(String id) => _driver.delete(tableName, id);

  @override
  Future<List<T>> findByField(String field, Object? value) {
    return list(
      query: DatabaseQuery(equals: <String, Object?>{field: value}),
    );
  }
}

/// Central façade giving features clean access to all MealMatrix repositories
/// without placing database logic inside UI widgets.
class MealMatrixDatabaseService {
  MealMatrixDatabaseService(this.driver)
      : families = DatabaseCrudRepository<Family>(
          driver: driver,
          tableName: MealMatrixSchema.families,
          fromMap: Family.fromMap,
        ),
        members = DatabaseCrudRepository<FamilyMember>(
          driver: driver,
          tableName: MealMatrixSchema.familyMembers,
          fromMap: FamilyMember.fromMap,
        ),
        preferences = DatabaseCrudRepository<FoodPreference>(
          driver: driver,
          tableName: MealMatrixSchema.foodPreferences,
          fromMap: FoodPreference.fromMap,
        ),
        allergies = DatabaseCrudRepository<Allergy>(
          driver: driver,
          tableName: MealMatrixSchema.allergies,
          fromMap: Allergy.fromMap,
        ),
        recipes = DatabaseCrudRepository<Recipe>(
          driver: driver,
          tableName: MealMatrixSchema.recipes,
          fromMap: Recipe.fromMap,
        ),
        ingredients = DatabaseCrudRepository<Ingredient>(
          driver: driver,
          tableName: MealMatrixSchema.ingredients,
          fromMap: Ingredient.fromMap,
        ),
        recipeIngredients = DatabaseCrudRepository<RecipeIngredient>(
          driver: driver,
          tableName: MealMatrixSchema.recipeIngredients,
          fromMap: RecipeIngredient.fromMap,
        ),
        weeklyPlans = DatabaseCrudRepository<WeeklyPlan>(
          driver: driver,
          tableName: MealMatrixSchema.weeklyPlans,
          fromMap: WeeklyPlan.fromMap,
        ),
        meals = DatabaseCrudRepository<Meal>(
          driver: driver,
          tableName: MealMatrixSchema.meals,
          fromMap: Meal.fromMap,
        ),
        mealHistory = DatabaseCrudRepository<MealHistory>(
          driver: driver,
          tableName: MealMatrixSchema.mealHistory,
          fromMap: MealHistory.fromMap,
        ),
        shoppingItems = DatabaseCrudRepository<ShoppingItem>(
          driver: driver,
          tableName: MealMatrixSchema.shoppingItems,
          fromMap: ShoppingItem.fromMap,
        ),
        nutritionRecords = DatabaseCrudRepository<NutritionRecord>(
          driver: driver,
          tableName: MealMatrixSchema.nutritionRecords,
          fromMap: NutritionRecord.fromMap,
        ),
        budgets = DatabaseCrudRepository<Budget>(
          driver: driver,
          tableName: MealMatrixSchema.budgets,
          fromMap: Budget.fromMap,
        ),
        festivals = DatabaseCrudRepository<Festival>(
          driver: driver,
          tableName: MealMatrixSchema.festivals,
          fromMap: Festival.fromMap,
        ),
        fastingDays = DatabaseCrudRepository<FastingDay>(
          driver: driver,
          tableName: MealMatrixSchema.fastingDays,
          fromMap: FastingDay.fromMap,
        ),
        cookingSteps = DatabaseCrudRepository<CookingStep>(
          driver: driver,
          tableName: MealMatrixSchema.cookingSteps,
          fromMap: CookingStep.fromMap,
        ),
        favorites = DatabaseCrudRepository<Favorite>(
          driver: driver,
          tableName: MealMatrixSchema.favorites,
          fromMap: Favorite.fromMap,
        ),
        settings = DatabaseCrudRepository<AppSetting>(
          driver: driver,
          tableName: MealMatrixSchema.appSettings,
          fromMap: AppSetting.fromMap,
        );

  final DatabaseDriver driver;

  final CrudRepository<Family> families;
  final CrudRepository<FamilyMember> members;
  final CrudRepository<FoodPreference> preferences;
  final CrudRepository<Allergy> allergies;
  final CrudRepository<Recipe> recipes;
  final CrudRepository<Ingredient> ingredients;
  final CrudRepository<RecipeIngredient> recipeIngredients;
  final CrudRepository<WeeklyPlan> weeklyPlans;
  final CrudRepository<Meal> meals;
  final CrudRepository<MealHistory> mealHistory;
  final CrudRepository<ShoppingItem> shoppingItems;
  final CrudRepository<NutritionRecord> nutritionRecords;
  final CrudRepository<Budget> budgets;
  final CrudRepository<Festival> festivals;
  final CrudRepository<FastingDay> fastingDays;
  final CrudRepository<CookingStep> cookingSteps;
  final CrudRepository<Favorite> favorites;
  final CrudRepository<AppSetting> settings;

  Future<List<Recipe>> searchRecipes(String queryText) {
    return recipes.list(
      query: DatabaseQuery(
        searchTerm: queryText,
        searchColumns: const <String>['title_en', 'title_ta', 'cuisine'],
        sortBy: 'title_en',
      ),
    );
  }

  Future<List<CookingStep>> getOrderedStepsForRecipe(String recipeId) {
    return cookingSteps.list(
      query: DatabaseQuery(
        equals: <String, Object?>{'recipe_id': recipeId},
        sortBy: 'step_order',
      ),
    );
  }

  Future<List<ShoppingItem>> getShoppingListForPlan(String weeklyPlanId) {
    return shoppingItems.list(
      query: DatabaseQuery(
        equals: <String, Object?>{'weekly_plan_id': weeklyPlanId},
        sortBy: 'category',
      ),
    );
  }
}
