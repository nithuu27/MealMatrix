import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/nutrition_service.dart';

/// Daily & weekly nutrition overview derived strictly from real recipe data.
class NutritionDashboardScreen extends StatelessWidget {
  const NutritionDashboardScreen({
    super.key,
    required this.weekMeals,
    required this.recipesById,
    this.nutritionService = const NutritionService(),
  });

  final List<Meal> weekMeals;
  final Map<String, Recipe> recipesById;
  final NutritionService nutritionService;

  static const List<String> _days = <String>[
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final WeeklyNutritionReport report = nutritionService.buildWeeklyReport(
      weekMeals: weekMeals,
      recipesById: recipesById,
    );
    final NutritionTotals wt = report.weeklyTotals;
    final MealMatrixColors colors = context.mealColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Nutrition')),
      body: SafeArea(
        child: MmResponsiveContainer(
          maxWidth: 760,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: AppSpacing.cardPadding,
                  decoration: BoxDecoration(
                    color: colors.aubergineSurface,
                    borderRadius: AppRadius.borderMd,
                  ),
                  child: Text(
                    NutritionService.nonMedicalNotice,
                    style: context.textTheme.bodySmall,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (!wt.hasData)
                  const MmEmptyState(
                    icon: Icons.analytics_outlined,
                    title: 'No Nutrition Data Yet',
                    message:
                        'Add calories and macro values to your planned recipes '
                        'to view daily and weekly totals.',
                  )
                else ...[
                  MmDashboardCard(
                    title: 'Weekly Average Daily Intake',
                    value: '${report.averageDailyCalories} kcal',
                    subtitle:
                        'Averaged across ${report.daysWithData} day(s) with data • '
                        '${wt.mealsWithData}/${wt.totalMeals} meals included',
                    icon: Icons.local_fire_department_outlined,
                    variant: MmCardVariant.accent,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Card(
                    child: Padding(
                      padding: AppSpacing.cardPaddingLg,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Weekly Macro Totals (Estimated)',
                            style: context.textTheme.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _MacroRow(
                            label: 'Protein',
                            value: '${wt.proteinG.round()} g',
                            ratio: _macroRatio(wt.proteinG, wt),
                            color: AppColors.aubergine,
                          ),
                          _MacroRow(
                            label: 'Carbohydrates',
                            value: '${wt.carbsG.round()} g',
                            ratio: _macroRatio(wt.carbsG, wt),
                            color: AppColors.champagneGold,
                          ),
                          _MacroRow(
                            label: 'Fat',
                            value: '${wt.fatG.round()} g',
                            ratio: _macroRatio(wt.fatG, wt),
                            color: AppColors.warmStoneMuted,
                          ),
                          _MacroRow(
                            label: 'Fibre',
                            value: '${wt.fiberG.round()} g',
                            ratio: _macroRatio(wt.fiberG, wt),
                            color: colors.success,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const MmSectionHeading(title: 'Daily Breakdown'),
                  const SizedBox(height: AppSpacing.xs),
                  ...report.dailySummaries.map(
                    (day) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: Card(
                        child: ListTile(
                          title: Text(_days[day.dayIndex]),
                          subtitle: Text(
                            day.totals.hasData
                                ? '${day.totals.calories} kcal • P ${day.totals.proteinG.round()}g • '
                                    'C ${day.totals.carbsG.round()}g • F ${day.totals.fatG.round()}g'
                                : 'No nutrition values recorded',
                          ),
                          trailing: Text(
                            '${day.totals.mealsWithData}/${day.totals.totalMeals}',
                            style: context.textTheme.labelMedium,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  double _macroRatio(double grams, NutritionTotals total) {
    final double sum =
        total.proteinG + total.carbsG + total.fatG + total.fiberG;
    if (sum <= 0) return 0;
    return (grams / sum).clamp(0.0, 1.0);
  }
}

class _MacroRow extends StatelessWidget {
  const _MacroRow({
    required this.label,
    required this.value,
    required this.ratio,
    required this.color,
  });

  final String label;
  final String value;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: context.textTheme.bodyMedium),
              Text(value, style: context.textTheme.titleSmall),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            color: color,
            borderRadius: AppRadius.borderPill,
          ),
        ],
      ),
    );
  }
}
