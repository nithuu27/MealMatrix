import '../../../core/database/meal_matrix_entities.dart';

/// Nutrition totals computed strictly from real recipe data scaled by servings.
class NutritionTotals {
  const NutritionTotals({
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.fiberG,
    required this.mealsWithData,
    required this.totalMeals,
  });

  final int calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final int mealsWithData;
  final int totalMeals;

  bool get hasData => mealsWithData > 0;
  bool get hasMissingMeals => mealsWithData < totalMeals;
}

/// Daily nutrition breakdown by meal slot.
class DailyNutritionSummary {
  const DailyNutritionSummary({
    required this.dayIndex,
    required this.totals,
    required this.bySlot,
  });

  final int dayIndex;
  final NutritionTotals totals;
  final Map<String, NutritionTotals> bySlot;
}

/// Weekly nutrition overview. Averages are calculated ONLY when real data exists.
class WeeklyNutritionReport {
  const WeeklyNutritionReport({
    required this.dailySummaries,
    required this.weeklyTotals,
    required this.daysWithData,
  });

  final List<DailyNutritionSummary> dailySummaries;
  final NutritionTotals weeklyTotals;
  final int daysWithData;

  int get averageDailyCalories =>
      daysWithData == 0 ? 0 : (weeklyTotals.calories / daysWithData).round();

  double get averageDailyProteinG =>
      daysWithData == 0 ? 0 : weeklyTotals.proteinG / daysWithData;
}

/// Pure-Dart nutrition calculator that never invents missing nutrition values.
class NutritionService {
  const NutritionService();

  static const String nonMedicalNotice =
      'Nutrition figures are informational estimates based on saved recipe '
      'entries — not medical advice or guaranteed health outcomes.';

  NutritionTotals calculateForMeals({
    required List<Meal> meals,
    required Map<String, Recipe> recipesById,
  }) {
    int cal = 0;
    double p = 0;
    double c = 0;
    double f = 0;
    double fib = 0;
    int withData = 0;

    for (final Meal m in meals) {
      final Recipe? r = recipesById[m.recipeId];
      if (r == null) continue;
      if (r.calories == 0 && r.proteinG == 0 && r.carbsG == 0 && r.fatG == 0) {
        continue;
      }
      final double scale = m.servings / (r.servings > 0 ? r.servings : 1);
      cal += (r.calories * scale).round();
      p += r.proteinG * scale;
      c += r.carbsG * scale;
      f += r.fatG * scale;
      fib += r.fiberG * scale;
      withData++;
    }

    return NutritionTotals(
      calories: cal,
      proteinG: p,
      carbsG: c,
      fatG: f,
      fiberG: fib,
      mealsWithData: withData,
      totalMeals: meals.length,
    );
  }

  WeeklyNutritionReport buildWeeklyReport({
    required List<Meal> weekMeals,
    required Map<String, Recipe> recipesById,
  }) {
    final List<DailyNutritionSummary> dailies = <DailyNutritionSummary>[];
    int daysWithData = 0;

    for (int d = 0; d < 7; d++) {
      final List<Meal> dayMeals =
          weekMeals.where((m) => m.dayIndex == d).toList(growable: false);
      final NutritionTotals total = calculateForMeals(
        meals: dayMeals,
        recipesById: recipesById,
      );
      if (total.hasData) daysWithData++;

      final Map<String, NutritionTotals> bySlot = <String, NutritionTotals>{};
      for (final String slot in const <String>['breakfast', 'lunch', 'dinner']) {
        bySlot[slot] = calculateForMeals(
          meals: dayMeals.where((m) => m.mealSlot == slot).toList(),
          recipesById: recipesById,
        );
      }
      dailies.add(
        DailyNutritionSummary(dayIndex: d, totals: total, bySlot: bySlot),
      );
    }

    final NutritionTotals weeklyTotals = calculateForMeals(
      meals: weekMeals,
      recipesById: recipesById,
    );
    return WeeklyNutritionReport(
      dailySummaries: dailies,
      weeklyTotals: weeklyTotals,
      daysWithData: daysWithData,
    );
  }
}
