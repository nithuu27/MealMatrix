import '../../../core/database/database_driver.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/database/repositories/entity_repositories.dart';

/// Today's resolved meal slot backed by real database records.
class DashboardMealSlot {
  const DashboardMealSlot({
    required this.slot,
    this.meal,
    this.recipe,
  });

  final String slot; // breakfast | lunch | dinner
  final Meal? meal;
  final Recipe? recipe;

  bool get isPlanned => meal != null;
}

/// Day-level indicator used by the 7-day preview strip on the dashboard.
class DashboardDayPreview {
  const DashboardDayPreview({
    required this.dayIndex,
    required this.label,
    required this.hasBreakfast,
    required this.hasLunch,
    required this.hasDinner,
  });

  final int dayIndex;
  final String label;
  final bool hasBreakfast;
  final bool hasLunch;
  final bool hasDinner;

  int get plannedCount =>
      (hasBreakfast ? 1 : 0) + (hasLunch ? 1 : 0) + (hasDinner ? 1 : 0);
}

/// Real nutrition totals aggregated strictly from assigned recipes.
class DashboardNutritionSummary {
  const DashboardNutritionSummary({
    required this.totalCalories,
    required this.totalProteinG,
    required this.totalCarbsG,
    required this.totalFatG,
    required this.mealsWithData,
    required this.totalPlannedMeals,
  });

  final int totalCalories;
  final double totalProteinG;
  final double totalCarbsG;
  final double totalFatG;
  final int mealsWithData;
  final int totalPlannedMeals;

  bool get hasAnyData => mealsWithData > 0 && totalCalories > 0;
  bool get isEstimated => mealsWithData > 0;
}

/// Aggregated shopping overview calculated from persisted shopping items.
class DashboardShoppingSummary {
  const DashboardShoppingSummary({
    required this.totalItems,
    required this.completedItems,
    required this.pendingItems,
    required this.estimatedCostMinor,
  });

  final int totalItems;
  final int completedItems;
  final int pendingItems;
  final int estimatedCostMinor;
}

/// Aggregated budget overview backed by persisted budget records.
class DashboardBudgetSummary {
  const DashboardBudgetSummary({
    required this.hasBudget,
    required this.currencyCode,
    required this.monthlyLimitMinor,
    required this.spentMinor,
  });

  final bool hasBudget;
  final String currencyCode;
  final int monthlyLimitMinor;
  final int spentMinor;

  int get remainingMinor => monthlyLimitMinor - spentMinor;

  /// Clamped 0.0–1.0 progress so UI bars never display negative/NaN values.
  double get usageRatio {
    if (!hasBudget || monthlyLimitMinor <= 0) return 0;
    return (spentMinor / monthlyLimitMinor).clamp(0.0, 1.0);
  }

  bool get isOverBudget => hasBudget && spentMinor > monthlyLimitMinor;
}

/// Complete real-data snapshot rendered by [AdminDashboardScreen].
class DashboardSnapshot {
  const DashboardSnapshot({
    required this.greeting,
    required this.adminName,
    required this.dateLabel,
    required this.family,
    required this.members,
    required this.dietCounts,
    required this.totalAllergies,
    required this.todayMeals,
    required this.weeklyPreview,
    required this.weeklyPlannedCount,
    required this.shopping,
    required this.nutrition,
    required this.budget,
    required this.hasActiveWeeklyPlan,
  });

  final String greeting;
  final String adminName;
  final String dateLabel;
  final Family? family;
  final List<FamilyMember> members;
  final Map<String, int> dietCounts;
  final int totalAllergies;
  final List<DashboardMealSlot> todayMeals;
  final List<DashboardDayPreview> weeklyPreview;
  final int weeklyPlannedCount;
  final DashboardShoppingSummary shopping;
  final DashboardNutritionSummary nutrition;
  final DashboardBudgetSummary budget;
  final bool hasActiveWeeklyPlan;

  int get todayPlannedCount => todayMeals.where((s) => s.isPlanned).length;
}

/// Loads and computes all dashboard metrics strictly from database records.
class DashboardDataLoader {
  DashboardDataLoader(this._db);

  final MealMatrixDatabaseService _db;

  static const List<String> _dayLabels = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _months = <String>[
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String greetingForHour(int hour) {
    if (hour < 12) return 'Good Morning!';
    if (hour < 17) return 'Good Afternoon!';
    return 'Good Evening!';
  }

  static String formatDate(DateTime date) =>
      '${date.day} ${_months[date.month - 1]} ${date.year}';

  static String formatMoney(int minorUnits, String currencyCode) {
    final String symbol = switch (currencyCode.toUpperCase()) {
      'INR' => '₹',
      'USD' => '\$',
      'EUR' => '€',
      'GBP' => '£',
      _ => '$currencyCode ',
    };
    final double major = minorUnits / 100.0;
    final String text =
        major % 1 == 0 ? major.toStringAsFixed(0) : major.toStringAsFixed(2);
    return '$symbol$text';
  }

  Future<DashboardSnapshot> load({
    required String adminId,
    required String adminName,
    DateTime? now,
  }) async {
    final DateTime current = now ?? DateTime.now();
    final int todayIndex = current.weekday - 1; // 0 = Mon .. 6 = Sun

    // Single pass queries (no duplicate database round-trips).
    final List<Family> families = await _db.families.findByField('admin_id', adminId);
    final Family? family = families.isEmpty ? null : families.first;

    final List<FamilyMember> members = family == null
        ? const <FamilyMember>[]
        : (await _db.members.findByField('family_id', family.id))
            .where((m) => m.isActive)
            .toList(growable: false);

    final Map<String, int> dietCounts = <String, int>{};
    int allergyCount = 0;
    for (final FamilyMember member in members) {
      dietCounts[member.dietType] = (dietCounts[member.dietType] ?? 0) + 1;
      allergyCount += (await _db.allergies.findByField('member_id', member.id)).length;
    }

    final List<WeeklyPlan> plans = family == null
        ? const <WeeklyPlan>[]
        : await _db.weeklyPlans.list(
            query: DatabaseQuery(
              equals: <String, Object?>{'family_id': family.id, 'status': 'active'},
              sortBy: 'week_start_date',
              descending: true,
              limit: 1,
            ),
          );
    final WeeklyPlan? activePlan = plans.isEmpty ? null : plans.first;

    final List<Meal> planMeals = activePlan == null
        ? const <Meal>[]
        : await _db.meals.findByField('weekly_plan_id', activePlan.id);

    final List<Recipe> allRecipes = await _db.recipes.list();
    final Map<String, Recipe> recipeMap = <String, Recipe>{
      for (final Recipe r in allRecipes) r.id: r,
    };

    // Today's slots.
    final List<DashboardMealSlot> todaySlots = <String>[
      'breakfast',
      'lunch',
      'dinner',
    ].map((slot) {
      Meal? matched;
      for (final Meal m in planMeals) {
        if (m.dayIndex == todayIndex && m.mealSlot == slot) {
          matched = m;
          break;
        }
      }
      return DashboardMealSlot(
        slot: slot,
        meal: matched,
        recipe: matched == null ? null : recipeMap[matched.recipeId],
      );
    }).toList(growable: false);

    // 7-day preview.
    final List<DashboardDayPreview> preview = List<DashboardDayPreview>.generate(
      7,
      (day) => DashboardDayPreview(
        dayIndex: day,
        label: _dayLabels[day],
        hasBreakfast: planMeals.any((m) => m.dayIndex == day && m.mealSlot == 'breakfast'),
        hasLunch: planMeals.any((m) => m.dayIndex == day && m.mealSlot == 'lunch'),
        hasDinner: planMeals.any((m) => m.dayIndex == day && m.mealSlot == 'dinner'),
      ),
    );

    // Shopping summary.
    final List<ShoppingItem> shoppingItems = activePlan == null
        ? const <ShoppingItem>[]
        : await _db.shoppingItems.findByField('weekly_plan_id', activePlan.id);
    final int completed = shoppingItems.where((i) => i.isChecked).length;
    final int pending = shoppingItems.length - completed;
    final int estimatedCost = shoppingItems.fold<int>(
      0,
      (sum, item) => sum + item.estimatedCostMinor,
    );

    // Nutrition summary computed strictly from assigned recipes & serving ratios.
    int totalCalories = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFat = 0;
    int mealsWithData = 0;
    for (final Meal m in planMeals) {
      final Recipe? r = recipeMap[m.recipeId];
      if (r == null) continue;
      if (r.calories == 0 && r.proteinG == 0 && r.carbsG == 0 && r.fatG == 0) {
        continue;
      }
      final double scale = m.servings / (r.servings > 0 ? r.servings : 1);
      totalCalories += (r.calories * scale).round();
      totalProtein += r.proteinG * scale;
      totalCarbs += r.carbsG * scale;
      totalFat += r.fatG * scale;
      mealsWithData++;
    }

    // Monthly budget summary.
    final List<Budget> monthlyBudgets = family == null
        ? const <Budget>[]
        : await _db.budgets.list(
            query: DatabaseQuery(
              equals: <String, Object?>{'family_id': family.id, 'period_type': 'monthly'},
              sortBy: 'period_start',
              descending: true,
              limit: 1,
            ),
          );
    final Budget? monthlyBudget = monthlyBudgets.isEmpty ? null : monthlyBudgets.first;
    final int actualShoppingSpend = shoppingItems.fold<int>(
      0,
      (sum, item) => sum + (item.actualCostMinor ?? 0),
    );
    final int spentMinor = monthlyBudget == null
        ? actualShoppingSpend
        : (monthlyBudget.actualSpendMinor > 0
            ? monthlyBudget.actualSpendMinor
            : actualShoppingSpend);

    return DashboardSnapshot(
      greeting: greetingForHour(current.hour),
      adminName: adminName,
      dateLabel: formatDate(current),
      family: family,
      members: members,
      dietCounts: dietCounts,
      totalAllergies: allergyCount,
      todayMeals: todaySlots,
      weeklyPreview: preview,
      weeklyPlannedCount: planMeals.length,
      shopping: DashboardShoppingSummary(
        totalItems: shoppingItems.length,
        completedItems: completed,
        pendingItems: pending,
        estimatedCostMinor: estimatedCost,
      ),
      nutrition: DashboardNutritionSummary(
        totalCalories: totalCalories,
        totalProteinG: totalProtein,
        totalCarbsG: totalCarbs,
        totalFatG: totalFat,
        mealsWithData: mealsWithData,
        totalPlannedMeals: planMeals.length,
      ),
      budget: DashboardBudgetSummary(
        hasBudget: monthlyBudget != null,
        currencyCode: monthlyBudget?.currencyCode ?? family?.currencyCode ?? 'INR',
        monthlyLimitMinor: monthlyBudget?.limitMinor ?? 0,
        spentMinor: spentMinor,
      ),
      hasActiveWeeklyPlan: activePlan != null,
    );
  }
}
