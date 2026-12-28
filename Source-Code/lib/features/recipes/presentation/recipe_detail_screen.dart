import 'package:flutter/material.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/database/database_driver.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../dashboard/domain/dashboard_summary.dart';
import '../../preferences/domain/ingredient_safety_service.dart';
import '../data/recipe_management_service.dart';

/// Displays full recipe details with serving-size ingredient scaling, ordered
/// cooking steps, nutrition honesty, allergy warning banner & safe delete.
class RecipeDetailScreen extends StatefulWidget {
  const RecipeDetailScreen({
    super.key,
    required this.recipeId,
    required this.recipeService,
    this.familyId,
    this.onEdit,
    this.onDeleted,
  });

  final String recipeId;
  final RecipeManagementService recipeService;
  final String? familyId;
  final ValueChanged<RecipeDetails>? onEdit;
  final VoidCallback? onDeleted;

  @override
  State<RecipeDetailScreen> createState() => _RecipeDetailScreenState();
}

class _RecipeDetailScreenState extends State<RecipeDetailScreen> {
  RecipeDetails? _details;
  int _servings = 4;
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final RecipeDetails details = await widget.recipeService.getRecipeDetails(
        widget.recipeId,
        familyId: widget.familyId,
      );
      if (!mounted) return;
      setState(() {
        _details = details;
        _servings = details.recipe.servings;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _toggleFavorite() async {
    final String? famId = widget.familyId;
    if (famId == null || _details == null) return;
    final bool nowFav = await widget.recipeService.toggleFavorite(
      familyId: famId,
      recipeId: widget.recipeId,
    );
    await _load();
    if (!mounted) return;
    MmFeedback.showInfo(
      context,
      nowFav ? 'Added to favorites.' : 'Removed from favorites.',
    );
  }

  Future<void> _deleteRecipe() async {
    final RecipeDetails? d = _details;
    if (d == null) return;
    final bool confirmed = await showMmConfirmDialog(
      context: context,
      title: 'Delete Recipe?',
      message:
          'Delete "${d.recipe.titleEn}"? Unrelated family and shopping records '
          'will remain safe.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.recipeService.deleteRecipe(d.recipe.id);
      if (!mounted) return;
      MmFeedback.showSuccess(context, 'Recipe deleted.');
      widget.onDeleted?.call();
    } on MealMatrixDbException catch (e) {
      if (!mounted) return;
      MmFeedback.showError(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: MmLoadingState(message: 'Loading recipe...'));
    }
    if (_error != null || _details == null) {
      return const Scaffold(
        body: MmEmptyState(
          icon: Icons.menu_book_outlined,
          title: 'Recipe Unavailable',
          message: 'This recipe could not be loaded.',
        ),
      );
    }

    final RecipeDetails d = _details!;
    final Recipe r = d.recipe;
    final MealMatrixColors colors = context.mealColors;

    return Scaffold(
      appBar: AppBar(
        title: Text(r.titleEn),
        actions: [
          if (widget.familyId != null)
            IconButton(
              tooltip: d.isFavorite ? 'Remove favorite' : 'Favorite',
              icon: Icon(
                d.isFavorite
                    ? Icons.favorite_rounded
                    : Icons.favorite_border_rounded,
                color: d.isFavorite ? colors.goldAccent : null,
              ),
              onPressed: _toggleFavorite,
            ),
          if (widget.onEdit != null)
            IconButton(
              tooltip: 'Edit Recipe',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => widget.onEdit!(d),
            ),
          IconButton(
            tooltip: 'Delete Recipe',
            icon: Icon(
              Icons.delete_outline_rounded,
              color: context.colorScheme.error,
            ),
            onPressed: _deleteRecipe,
          ),
        ],
      ),
      body: SafeArea(
        child: MmResponsiveContainer(
          maxWidth: 720,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (d.safety != null && d.safety!.hasWarning) ...[
                  Container(
                    padding: AppSpacing.cardPadding,
                    decoration: BoxDecoration(
                      color: colors.warningContainer,
                      borderRadius: AppRadius.borderMd,
                      border: Border.all(
                        color: d.safety!.isBlocked
                            ? context.colorScheme.error
                            : colors.goldAccent,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.safety!.isBlocked
                              ? 'Allergy Warning — Unsafe for Family Plan'
                              : 'Incomplete Ingredient Data',
                          style: context.textTheme.titleSmall?.copyWith(
                            color: d.safety!.isBlocked
                                ? context.colorScheme.error
                                : colors.goldOnSurfaceText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(d.safety!.reason, style: context.textTheme.bodySmall),
                        const SizedBox(height: 2),
                        Text(
                          SafetyCheckResult.medicalDisclaimer,
                          style: context.textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    Chip(label: Text(r.cuisine)),
                    Chip(label: Text(r.mealSlot.toUpperCase())),
                    Chip(label: Text(r.dietType)),
                    Chip(label: Text('Prep ${r.prepMinutes}m • Cook ${r.cookMinutes}m')),
                    if (r.estimatedCostMinor > 0)
                      Chip(
                        label: Text(
                          DashboardDataLoader.formatMoney(
                            r.estimatedCostMinor,
                            'INR',
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // ── Servings Scaler + Ingredients ──────────────────────────
                Row(
                  children: [
                    const Expanded(
                      child: MmSectionHeading(title: 'Ingredients'),
                    ),
                    IconButton(
                      tooltip: 'Decrease servings',
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                      onPressed: _servings > 1
                          ? () => setState(() => _servings--)
                          : null,
                    ),
                    Text('$_servings srv', style: context.textTheme.titleSmall),
                    IconButton(
                      tooltip: 'Increase servings',
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      onPressed: () => setState(() => _servings++),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                if (d.ingredients.isEmpty)
                  Text(
                    'No ingredients recorded for this recipe.',
                    style: context.textTheme.bodyMedium,
                  )
                else
                  Card(
                    child: Padding(
                      padding: AppSpacing.cardPadding,
                      child: Column(
                        children: d.ingredients.map((item) {
                          final double qty = item.scaledQuantity(
                            baseServings: r.servings,
                            targetServings: _servings,
                          );
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${item.ingredient.nameEn}'
                                    '${item.link.isOptional ? " (optional)" : ""}',
                                    style: context.textTheme.bodyLarge,
                                  ),
                                ),
                                Text(
                                  '$qty ${item.link.unit}',
                                  style: context.textTheme.titleSmall?.copyWith(
                                    color: colors.goldOnSurfaceText,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(growable: false),
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),

                // ── Nutrition ──────────────────────────────────────────────
                MmSectionHeading(
                  title: 'Nutrition',
                  subtitle: d.hasNutrition
                      ? 'Per ${r.servings} base servings (estimated)'
                      : 'Unavailable for this recipe',
                ),
                const SizedBox(height: AppSpacing.xs),
                if (d.hasNutrition)
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      Chip(label: Text('${r.calories} kcal')),
                      Chip(label: Text('Protein ${r.proteinG}g')),
                      Chip(label: Text('Carbs ${r.carbsG}g')),
                      Chip(label: Text('Fat ${r.fatG}g')),
                      Chip(label: Text('Fiber ${r.fiberG}g')),
                    ],
                  ),
                const SizedBox(height: AppSpacing.lg),

                // ── Cooking Steps ──────────────────────────────────────────
                const MmSectionHeading(title: 'Cooking Instructions'),
                const SizedBox(height: AppSpacing.xs),
                if (d.steps.isEmpty)
                  Text(
                    'No cooking steps recorded yet.',
                    style: context.textTheme.bodyMedium,
                  )
                else
                  ...d.steps.map(
                    (step) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: colors.aubergineSurface,
                            child: Text(
                              '${step.stepOrder}',
                              style: context.textTheme.titleSmall,
                            ),
                          ),
                          title: Text(step.instructionEn),
                          subtitle: step.timerSeconds > 0
                              ? Text(
                                  'Timer: ${(step.timerSeconds / 60).ceil()} min',
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
