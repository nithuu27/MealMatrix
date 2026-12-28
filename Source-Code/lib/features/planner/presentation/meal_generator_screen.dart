import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../dashboard/domain/dashboard_summary.dart';
import '../data/weekly_planner_service.dart';
import '../domain/rule_based_meal_generator.dart';

/// Rule-based weekly menu generator screen with transparent preview-before-save.
///
/// Explicitly discloses that selection is rule-based (not AI) and requires
/// confirmation before overwriting existing meals.
class MealGeneratorScreen extends StatefulWidget {
  const MealGeneratorScreen({
    super.key,
    required this.plan,
    required this.plannerService,
    required this.generator,
    required this.recipes,
    required this.ingredientsByRecipeId,
    required this.members,
    required this.familyAllergies,
    required this.familyPreferences,
    required this.recentHistory,
    required this.existingMealCount,
    required this.onSaved,
  });

  final WeeklyPlan plan;
  final WeeklyPlannerService plannerService;
  final RuleBasedMealGenerator generator;
  final List<Recipe> recipes;
  final Map<String, List<Ingredient>> ingredientsByRecipeId;
  final List<FamilyMember> members;
  final List<Allergy> familyAllergies;
  final List<FoodPreference> familyPreferences;
  final List<MealHistory> recentHistory;
  final int existingMealCount;
  final VoidCallback onSaved;

  @override
  State<MealGeneratorScreen> createState() => _MealGeneratorScreenState();
}

class _MealGeneratorScreenState extends State<MealGeneratorScreen> {
  static const List<String> _days = <String>[
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun',
  ];

  int _servings = 4;
  bool _prioritizeVariety = true;
  bool _generating = false;
  bool _saving = false;
  MealGenerationResult? _preview;

  void _runGeneration() {
    setState(() => _generating = true);
    final MealGenerationResult result = widget.generator.generate(
      options: MealGenerationOptions(
        servings: _servings,
        prioritizeVariety: _prioritizeVariety,
      ),
      recipes: widget.recipes,
      ingredientsByRecipeId: widget.ingredientsByRecipeId,
      members: widget.members,
      familyAllergies: widget.familyAllergies,
      familyPreferences: widget.familyPreferences,
      recentHistory: widget.recentHistory,
    );
    setState(() {
      _preview = result;
      _generating = false;
    });
  }

  Future<void> _savePlan() async {
    final MealGenerationResult? result = _preview;
    if (result == null || result.proposals.isEmpty || _saving) return;

    if (widget.existingMealCount > 0) {
      final bool overwrite = await showMmConfirmDialog(
        context: context,
        title: 'Overwrite Existing Plan?',
        message:
            'This week already has ${widget.existingMealCount} planned meal(s). '
            'Saving this generated menu will replace matching slots.',
        confirmLabel: 'Overwrite & Save',
        isDestructive: true,
      );
      if (!overwrite || !mounted) return;
    }

    setState(() => _saving = true);
    try {
      for (final GeneratedMealProposal p in result.proposals) {
        await widget.plannerService.assignOrReplaceMeal(
          plan: widget.plan,
          dayIndex: p.dayIndex,
          mealSlot: p.mealSlot,
          recipe: p.recipe,
          servings: p.servings,
          dayType: p.dayType,
        );
      }
      if (!mounted) return;
      MmFeedback.showSuccess(context, 'Generated weekly plan saved.');
      widget.onSaved();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;
    final MealGenerationResult? preview = _preview;

    return Scaffold(
      appBar: AppBar(title: const Text('Generate Weekly Menu')),
      body: SafeArea(
        child: MmResponsiveContainer(
          maxWidth: 720,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Transparent rule-based planner (not AI): enforces family '
                  'allergy safety first, then dietary rules, preferences, '
                  'variety, nutrition and budget.',
                  style: context.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Text('Family servings:', style: context.textTheme.titleSmall),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                      onPressed: _servings > 1
                          ? () => setState(() => _servings--)
                          : null,
                    ),
                    Text('$_servings', style: context.textTheme.titleMedium),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      onPressed: () => setState(() => _servings++),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Prioritize variety & avoid repeats'),
                  value: _prioritizeVariety,
                  onChanged: (v) => setState(() => _prioritizeVariety = v),
                ),
                const SizedBox(height: AppSpacing.sm),
                MmPrimaryButton(
                  label: preview == null ? 'Generate Plan' : 'Regenerate Plan',
                  icon: Icons.auto_fix_high_rounded,
                  isLoading: _generating,
                  onPressed: _runGeneration,
                ),
                if (preview != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  if (preview.warnings.isNotEmpty) ...[
                    Container(
                      padding: AppSpacing.cardPadding,
                      decoration: BoxDecoration(
                        color: colors.warningContainer,
                        borderRadius: AppRadius.borderMd,
                        border: Border.all(color: colors.goldAccent),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: preview.warnings
                            .map(
                              (w) => Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text('• $w', style: context.textTheme.bodySmall),
                              ),
                            )
                            .toList(growable: false),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  MmSectionHeading(
                    title: 'Preview (${preview.proposals.length} meals)',
                    subtitle: preview.hasReliableCostData
                        ? 'Est. cost: ${DashboardDataLoader.formatMoney(preview.estimatedTotalCostMinor, "INR")}'
                        : 'Cost data incomplete for some dishes',
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ...preview.proposals.map(
                    (p) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: MmMealCard(
                        slotLabel: '${_days[p.dayIndex]} • ${p.mealSlot.toUpperCase()}',
                        dishTitle: p.recipe.titleEn,
                        metaLine: '${p.servings} srv • ${p.rationale}',
                        dayTypeBadge: p.dayType == 'regular' ? null : p.dayType.toUpperCase(),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  MmPrimaryButton(
                    label: 'Save Plan',
                    icon: Icons.save_outlined,
                    isLoading: _saving,
                    onPressed: preview.proposals.isEmpty ? null : _savePlan,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
