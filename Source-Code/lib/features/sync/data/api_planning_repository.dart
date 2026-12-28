import '../../../core/network/meal_matrix_api_client.dart';

/// Unified REST repository covering all family-scoped MealMatrix modules
/// (dashboard, nutrition, recipes, favorites, weekly plans, meals, history,
/// shopping, budgets, expenses, festivals, fasting, leftovers, notifications,
/// and user settings).
class ApiPlanningRepository {
  ApiPlanningRepository(this._client);

  final MealMatrixApiClient _client;

  Future<Map<String, dynamic>> getDashboardSummary(String familyId) =>
      _client.getDashboardSummary(familyId);

  Future<Map<String, dynamic>> getWeeklyNutrition(
    String familyId,
    String planId,
  ) =>
      _client.getWeeklyNutritionSummary(familyId, planId);

  // Recipes & Favorites
  Future<List<dynamic>> listRecipes(String familyId) =>
      _client.getFamilyList(familyId, 'recipes');
  Future<Map<String, dynamic>> saveRecipe(
    String familyId,
    Map<String, Object?> payload,
  ) =>
      _client.postFamilyItem(familyId, 'recipes', payload);
  Future<void> deleteRecipe(String familyId, String recipeId) async =>
      _client.deleteRecipe(familyId, recipeId);
  Future<List<dynamic>> listFavorites(String familyId) =>
      _client.listFavorites(familyId);
  Future<Map<String, dynamic>> setFavorite(
    String familyId,
    String recipeId,
    bool favorite,
  ) =>
      _client.setFavorite(familyId, recipeId, favorite: favorite);

  // Weekly Plans, Meals & History
  Future<List<dynamic>> listWeeklyPlans(String familyId) =>
      _client.getFamilyList(familyId, 'weekly-plans');
  Future<Map<String, dynamic>> createOrGetWeeklyPlan(
    String familyId,
    Map<String, Object?> payload,
  ) =>
      _client.postFamilyItem(familyId, 'weekly-plans', payload);
  Future<List<dynamic>> listMeals(String familyId, String planId) =>
      _client.getWeeklyPlanMeals(familyId, planId);
  Future<Map<String, dynamic>> upsertMeal(
    String familyId,
    String planId,
    Map<String, Object?> payload,
  ) =>
      _client.upsertWeeklyPlanMeal(familyId, planId, payload);
  Future<void> deleteMeal(String familyId, String planId, String mealId) async =>
      _client.deleteMeal(familyId, planId, mealId);
  Future<List<dynamic>> listHistory(String familyId) =>
      _client.getFamilyList(familyId, 'history');
  Future<Map<String, dynamic>> addHistory(
    String familyId,
    Map<String, Object?> payload,
  ) =>
      _client.postFamilyItem(familyId, 'history', payload);

  // Shopping
  Future<List<dynamic>> listShopping(String familyId, String planId) =>
      _client.getWeeklyPlanShopping(familyId, planId);
  Future<Map<String, dynamic>> saveShoppingItem(
    String familyId,
    String planId,
    Map<String, Object?> payload,
  ) =>
      _client.saveShoppingItem(familyId, planId, payload);
  Future<void> deleteShoppingItem(
    String familyId,
    String planId,
    String itemId,
  ) async =>
      _client.deleteShoppingItem(familyId, planId, itemId);

  // Budgets & Expenses
  Future<List<dynamic>> listBudgets(String familyId) =>
      _client.getFamilyList(familyId, 'budgets');
  Future<Map<String, dynamic>> saveBudget(
    String familyId,
    Map<String, Object?> payload,
  ) =>
      _client.postFamilyItem(familyId, 'budgets', payload);
  Future<void> deleteBudget(String familyId, String id) async =>
      _client.deleteFamilyItem(familyId, 'budgets', id);

  Future<List<dynamic>> listExpenses(String familyId) =>
      _client.getFamilyList(familyId, 'expenses');
  Future<Map<String, dynamic>> addExpense(
    String familyId,
    Map<String, Object?> payload,
  ) =>
      _client.postFamilyItem(familyId, 'expenses', payload);
  Future<void> deleteExpense(String familyId, String id) async =>
      _client.deleteFamilyItem(familyId, 'expenses', id);

  // Festivals & Fasting
  Future<List<dynamic>> listFestivals(String familyId) =>
      _client.getFamilyList(familyId, 'festivals');
  Future<Map<String, dynamic>> addFestival(
    String familyId,
    Map<String, Object?> payload,
  ) =>
      _client.postFamilyItem(familyId, 'festivals', payload);
  Future<void> deleteFestival(String familyId, String id) async =>
      _client.deleteFamilyItem(familyId, 'festivals', id);

  Future<List<dynamic>> listFastingDays(String familyId) =>
      _client.getFamilyList(familyId, 'fasting-days');
  Future<Map<String, dynamic>> addFastingDay(
    String familyId,
    Map<String, Object?> payload,
  ) =>
      _client.postFamilyItem(familyId, 'fasting-days', payload);
  Future<void> deleteFastingDay(String familyId, String id) async =>
      _client.deleteFamilyItem(familyId, 'fasting-days', id);

  // Leftovers & Notifications
  Future<List<dynamic>> listLeftovers(String familyId) =>
      _client.getFamilyList(familyId, 'leftovers');
  Future<Map<String, dynamic>> saveLeftover(
    String familyId,
    Map<String, Object?> payload,
  ) =>
      _client.postFamilyItem(familyId, 'leftovers', payload);
  Future<void> deleteLeftover(String familyId, String id) async =>
      _client.deleteFamilyItem(familyId, 'leftovers', id);

  Future<List<dynamic>> listNotifications() => _client.myNotifications();
  Future<void> markNotificationRead(String id) async =>
      _client.markNotificationRead(id);

  // Settings
  Future<Map<String, dynamic>> getSettings() => _client.getSettings();
  Future<Map<String, dynamic>> updateSettings({
    String? languageCode,
    String? themeMode,
    bool? notificationsEnabled,
  }) =>
      _client.updateSettings(
        languageCode: languageCode,
        themeMode: themeMode,
        notificationsEnabled: notificationsEnabled,
      );
}
