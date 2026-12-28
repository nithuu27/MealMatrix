import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../recipes/data/recipe_management_service.dart';
import '../domain/cooking_timer_controller.dart';

/// Guided step-by-step Cooking Assistant with integrated **Amma Mode**
/// (large high-contrast text, minimal controls) and lifecycle-safe step timers.
///
/// Marks a meal completed in `MealHistory` ONLY when the user finishes cooking —
/// never merely by opening the screen.
class GuidedCookingScreen extends StatefulWidget {
  const GuidedCookingScreen({
    super.key,
    required this.recipeDetails,
    required this.targetServings,
    this.initialAmmaMode = false,
    this.onCookingFinished,
  });

  final RecipeDetails recipeDetails;
  final int targetServings;
  final bool initialAmmaMode;
  final Future<void> Function()? onCookingFinished;

  @override
  State<GuidedCookingScreen> createState() => _GuidedCookingScreenState();
}

class _GuidedCookingScreenState extends State<GuidedCookingScreen> {
  final CookingTimerController _timers = CookingTimerController();
  late bool _ammaMode;
  int _stepIndex = 0;
  bool _finished = false;
  bool _savingFinish = false;

  @override
  void initState() {
    super.initState();
    _ammaMode = widget.initialAmmaMode;
    for (final CookingStep step in widget.recipeDetails.steps) {
      if (step.timerSeconds > 0) {
        _timers.ensureTimer(
          id: step.id,
          label: 'Step ${step.stepOrder}',
          duration: Duration(seconds: step.timerSeconds),
        );
      }
    }
  }

  Future<void> _finishCooking() async {
    if (_savingFinish) return;
    setState(() => _savingFinish = true);
    try {
      await widget.onCookingFinished?.call();
      if (!mounted) return;
      setState(() {
        _finished = true;
        _savingFinish = false;
      });
    } finally {
      if (mounted) setState(() => _savingFinish = false);
    }
  }

  @override
  void dispose() {
    _timers.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final RecipeDetails d = widget.recipeDetails;
    final List<CookingStep> steps = d.steps;
    final MealMatrixColors colors = context.mealColors;

    if (_finished) {
      return Scaffold(
        body: SafeArea(
          child: MmEmptyState(
            icon: Icons.check_circle_outline_rounded,
            title: 'Cooking Complete!',
            message:
                '"${d.recipe.titleEn}" has been recorded in your meal history.',
            actionLabel: 'Done',
            onActionTap: () => Navigator.of(context).pop(),
          ),
        ),
      );
    }

    if (steps.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(d.recipe.titleEn)),
        body: MmEmptyState(
          icon: Icons.soup_kitchen_outlined,
          title: 'No Cooking Steps Yet',
          message: 'Add ordered instructions to this recipe to use Guided Cooking.',
          actionLabel: 'Mark Cooked',
          onActionTap: _finishCooking,
        ),
      );
    }

    final CookingStep current = steps[_stepIndex];
    final bool isLast = _stepIndex == steps.length - 1;
    final double bodyFontSize = _ammaMode ? 24 : 18;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _ammaMode ? 'Amma Mode • ${d.recipe.titleEn}' : d.recipe.titleEn,
        ),
        actions: [
          TextButton.icon(
            onPressed: () => setState(() => _ammaMode = !_ammaMode),
            icon: Icon(
              _ammaMode ? Icons.text_fields_rounded : Icons.accessibility_new_rounded,
              size: 18,
            ),
            label: Text(_ammaMode ? 'Standard' : 'Amma Mode'),
          ),
        ],
      ),
      body: SafeArea(
        child: MmResponsiveContainer(
          maxWidth: 720,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(
                value: (_stepIndex + 1) / steps.length,
                minHeight: _ammaMode ? 10 : 6,
                borderRadius: AppRadius.borderPill,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Step ${current.stepOrder} of ${steps.length} • '
                '${widget.targetServings} servings',
                style: _ammaMode
                    ? context.textTheme.titleMedium
                    : context.textTheme.labelMedium,
              ),
              const SizedBox(height: AppSpacing.md),

              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ── Main Instruction Card ────────────────────────────
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        decoration: BoxDecoration(
                          color: _ammaMode
                              ? AppColors.aubergineDeep
                              : (context.isDarkMode
                                  ? AppColors.darkSurfaceElevated
                                  : AppColors.white),
                          borderRadius: AppRadius.borderXl,
                          border: Border.all(
                            color: _ammaMode
                                ? AppColors.champagneGold
                                : colors.cardBorder,
                            width: _ammaMode ? 2 : 1,
                          ),
                        ),
                        child: Text(
                          current.instructionEn,
                          style: context.textTheme.headlineMedium?.copyWith(
                            fontSize: bodyFontSize,
                            height: 1.5,
                            color: _ammaMode
                                ? AppColors.white
                                : colors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),

                      // ── Lifecycle-Safe Timer ─────────────────────────────
                      if (current.timerSeconds > 0)
                        ListenableBuilder(
                          listenable: _timers,
                          builder: (ctx, _) {
                            final CookingTimerState? t =
                                _timers.getById(current.id);
                            if (t == null) return const SizedBox.shrink();
                            final DateTime nowUtc = DateTime.now().toUtc();
                            return Card(
                              child: Padding(
                                padding: AppSpacing.cardPaddingLg,
                                child: Column(
                                  children: [
                                    Text(
                                      t.formattedRemaining(nowUtc),
                                      style: context.textTheme.displayMedium
                                          ?.copyWith(
                                        color: t.isCompleted
                                            ? colors.success
                                            : colors.goldOnSurfaceText,
                                      ),
                                    ),
                                    if (t.isCompleted)
                                      Text(
                                        'Timer Complete!',
                                        style: context.textTheme.titleSmall
                                            ?.copyWith(color: colors.success),
                                      ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Wrap(
                                      spacing: AppSpacing.xs,
                                      children: [
                                        MmPrimaryButton(
                                          label: t.isRunning ? 'Pause' : 'Start',
                                          fullWidth: false,
                                          icon: t.isRunning
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          onPressed: () => t.isRunning
                                              ? _timers.pause(t.id)
                                              : _timers.start(t.id),
                                        ),
                                        MmSecondaryButton(
                                          label: 'Reset',
                                          fullWidth: false,
                                          icon: Icons.replay_rounded,
                                          onPressed: () => _timers.reset(t.id),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      if (d.ingredients.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Card(
                          child: Padding(
                            padding: AppSpacing.cardPadding,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Scaled Ingredients (${widget.targetServings} srv)',
                                  style: _ammaMode
                                      ? context.textTheme.titleLarge
                                      : context.textTheme.titleSmall,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                ...d.ingredients.map((item) {
                                  final double qty = item.scaledQuantity(
                                    baseServings: d.recipe.servings,
                                    targetServings: widget.targetServings,
                                  );
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 3),
                                    child: Text(
                                      '• ${item.ingredient.nameEn}: $qty ${item.link.unit}',
                                      style: TextStyle(
                                        fontSize: _ammaMode ? 18 : 14,
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Controls ─────────────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: MmSecondaryButton(
                      label: 'Previous',
                      icon: Icons.arrow_back_rounded,
                      onPressed: _stepIndex > 0
                          ? () => setState(() => _stepIndex--)
                          : null,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 2,
                    child: MmPrimaryButton(
                      label: isLast ? 'Finish Cooking' : 'Next Step',
                      icon: isLast
                          ? Icons.check_circle_outline_rounded
                          : Icons.arrow_forward_rounded,
                      isLoading: _savingFinish,
                      onPressed: isLast
                          ? _finishCooking
                          : () => setState(() => _stepIndex++),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Entry dashboard for the Cooking tab letting users pick a recipe or jump
/// straight into Amma Mode.
class CookingDashboardScreen extends StatelessWidget {
  const CookingDashboardScreen({
    super.key,
    required this.recipeService,
    this.familyId,
    this.defaultServings = 4,
  });

  final RecipeManagementService recipeService;
  final String? familyId;
  final int defaultServings;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cooking Assistant')),
      body: FutureBuilder(
        future: recipeService.browseRecipes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const MmLoadingState(message: 'Loading recipes...');
          }
          final recipes = snapshot.data ?? const <Recipe>[];
          if (recipes.isEmpty) {
            return const MmEmptyState(
              icon: Icons.soup_kitchen_outlined,
              title: 'No Recipes Available',
              message:
                  'Add recipes first to use step-by-step guided cooking, '
                  'timers and Amma Mode.',
            );
          }

          return MmResponsiveContainer(
            child: ListView.separated(
              itemCount: recipes.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
              itemBuilder: (ctx, i) {
                final Recipe r = recipes[i];
                return Card(
                  child: ListTile(
                    title: Text(r.titleEn),
                    subtitle: Text('${r.prepMinutes + r.cookMinutes} min • ${r.dietType}'),
                    trailing: Wrap(
                      spacing: 4,
                      children: [
                        TextButton(
                          child: const Text('Amma Mode'),
                          onPressed: () async {
                            final details = await recipeService.getRecipeDetails(
                              r.id,
                              familyId: familyId,
                            );
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).push(
                              MaterialPageRoute<void>(
                                builder: (_) => GuidedCookingScreen(
                                  recipeDetails: details,
                                  targetServings: defaultServings,
                                  initialAmmaMode: true,
                                ),
                              ),
                            );
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.play_arrow_rounded),
                          onPressed: () async {
                            final details = await recipeService.getRecipeDetails(
                              r.id,
                              familyId: familyId,
                            );
                            if (!ctx.mounted) return;
                            Navigator.of(ctx).push(
                              MaterialPageRoute<void>(
                                builder: (_) => GuidedCookingScreen(
                                  recipeDetails: details,
                                  targetServings: defaultServings,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
