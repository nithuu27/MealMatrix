import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/database/database_driver.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../recipes/data/recipe_management_service.dart';
import '../../recipes/presentation/recipe_library_screen.dart';
import '../data/weekly_planner_service.dart';

/// Interactive seven-day family meal planner (Monday–Sunday × B/L/D).
class WeeklyPlannerScreen extends StatefulWidget {
  const WeeklyPlannerScreen({
    super.key,
    required this.familyId,
    required this.plannerService,
    required this.recipeService,
    this.defaultServings = 4,
    this.initialDayIndex,
    this.onOpenAutoGenerator,
    this.onPlanChanged,
  });

  final String familyId;
  final WeeklyPlannerService plannerService;
  final RecipeManagementService recipeService;
  final int defaultServings;
  final int? initialDayIndex;
  final ValueChanged<WeeklyPlan>? onOpenAutoGenerator;
  final VoidCallback? onPlanChanged;

  @override
  State<WeeklyPlannerScreen> createState() => _WeeklyPlannerScreenState();
}

class _WeeklyPlannerScreenState extends State<WeeklyPlannerScreen> {
  static const List<String> _dayNames = <String>[
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
  ];
  static const List<String> _slots = <String>['breakfast', 'lunch', 'dinner'];

  late DateTime _weekStart;
  late int _selectedDay;
  WeeklyPlan? _plan;
  List<PlannedMealView> _meals = const <PlannedMealView>[];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final DateTime now = DateTime.now();
    _weekStart = WeeklyPlannerService.mondayOf(now);
    _selectedDay = widget.initialDayIndex ?? (now.weekday - 1);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final WeeklyPlan plan = await widget.plannerService.getOrCreateWeeklyPlan(
      familyId: widget.familyId,
      weekDate: _weekStart,
    );
    final List<PlannedMealView> views =
        await widget.plannerService.loadMealsForPlan(
      weeklyPlanId: plan.id,
      familyId: widget.familyId,
    );
    if (!mounted) return;
    setState(() {
      _plan = plan;
      _meals = views;
      _loading = false;
    });
  }

  void _shiftWeek(int deltaDays) {
    setState(() => _weekStart = _weekStart.add(Duration(days: deltaDays)));
    _load();
  }

  PlannedMealView? _mealAt(int dayIndex, String slot) {
    for (final PlannedMealView v in _meals) {
      if (v.meal.dayIndex == dayIndex && v.meal.mealSlot == slot) return v;
    }
    return null;
  }

  Future<void> _assignOrReplace(String slot, {PlannedMealView? existing}) async {
    final WeeklyPlan? plan = _plan;
    if (plan == null) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeCtx) => RecipeLibraryScreen(
          recipeService: widget.recipeService,
          familyId: widget.familyId,
          selectionMode: true,
          onSelectRecipe: (details) async {
            Navigator.of(routeCtx).pop();
            try {
              await widget.plannerService.assignOrReplaceMeal(
                plan: plan,
                dayIndex: _selectedDay,
                mealSlot: slot,
                recipe: details.recipe,
                servings: existing?.meal.servings ?? widget.defaultServings,
                dayType: existing?.meal.dayType ?? 'regular',
              );
              await _load();
              widget.onPlanChanged?.call();
            } on MealMatrixDbException catch (e) {
              if (!mounted) return;
              MmFeedback.showError(context, e.message);
            }
          },
        ),
      ),
    );
  }

  Future<void> _markCompleted(PlannedMealView view) async {
    await widget.plannerService.markCompleted(
      meal: view.meal,
      familyId: widget.familyId,
    );
    await _load();
    widget.onPlanChanged?.call();
    if (!mounted) return;
    MmFeedback.showSuccess(context, 'Marked complete & saved to history.');
  }

  Future<void> _removeMeal(PlannedMealView view) async {
    final bool ok = await showMmConfirmDialog(
      context: context,
      title: 'Remove Planned Meal?',
      message: 'Clear "${view.recipe.titleEn}" from this slot?',
      confirmLabel: 'Remove',
      isDestructive: true,
    );
    if (!ok) return;
    await widget.plannerService.removeMeal(view.meal.id);
    await _load();
    widget.onPlanChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;
    final String weekLabel = WeeklyPlannerService.formatIsoDate(_weekStart);
    final DateTime today = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Weekly Planner'),
        actions: [
          if (widget.onOpenAutoGenerator != null && _plan != null)
            IconButton(
              tooltip: 'Auto-Generate Week',
              icon: const Icon(Icons.auto_fix_high_rounded),
              onPressed: () => widget.onOpenAutoGenerator!(_plan!),
            ),
        ],
      ),
      body: SafeArea(
        child: MmResponsiveContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Week Switcher ──────────────────────────────────────────
              Row(
                children: [
                  IconButton(
                    tooltip: 'Previous week',
                    icon: const Icon(Icons.chevron_left_rounded),
                    onPressed: () => _shiftWeek(-7),
                  ),
                  Expanded(
                    child: Text(
                      'Week of $weekLabel',
                      textAlign: TextAlign.center,
                      style: context.textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next week',
                    icon: const Icon(Icons.chevron_right_rounded),
                    onPressed: () => _shiftWeek(7),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),

              // ── 7-Day Selector ─────────────────────────────────────────
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List<Widget>.generate(7, (i) {
                    final DateTime d = _weekStart.add(Duration(days: i));
                    final bool isSelected = i == _selectedDay;
                    final bool isToday = d.year == today.year &&
                        d.month == today.month &&
                        d.day == today.day;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(
                          '${_dayNames[i].substring(0, 3)} ${d.day}'
                          '${isToday ? " •" : ""}',
                        ),
                        selected: isSelected,
                        onSelected: (_) => setState(() => _selectedDay = i),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              Expanded(
                child: _loading
                    ? const MmLoadingState(message: 'Loading weekly plan...')
                    : ListView(
                        children: [
                          MmSectionHeading(
                            title: _dayNames[_selectedDay],
                            subtitle:
                                '${_meals.length} of 21 weekly slots planned',
                            actionLabel: widget.onOpenAutoGenerator != null &&
                                    _plan != null
                                ? 'Generate'
                                : null,
                            onActionTap: widget.onOpenAutoGenerator != null &&
                                    _plan != null
                                ? () => widget.onOpenAutoGenerator!(_plan!)
                                : null,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          ..._slots.map((slot) {
                            final PlannedMealView? view =
                                _mealAt(_selectedDay, slot);
                            final String slotTitle =
                                slot[0].toUpperCase() + slot.substring(1);

                            if (view == null) {
                              return Padding(
                                padding:
                                    const EdgeInsets.only(bottom: AppSpacing.sm),
                                child: MmMealCard(
                                  slotLabel: slotTitle,
                                  dishTitle: 'Not planned',
                                  metaLine: 'Tap to assign an allergy-safe recipe',
                                  onTap: () => _assignOrReplace(slot),
                                  trailingAction: Icon(
                                    Icons.add_circle_outline_rounded,
                                    color: colors.goldOnSurfaceText,
                                  ),
                                ),
                              );
                            }

                            final String status = view.meal.isCompleted
                                ? 'Completed'
                                : 'Planned';
                            final String meta =
                                '${view.meal.servings} servings • '
                                '${view.recipe.prepMinutes + view.recipe.cookMinutes}m • '
                                '$status'
                                '${view.safety.isBlocked ? " • ALLERGY ALERT" : ""}';

                            return Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: MmMealCard(
                                slotLabel: slotTitle,
                                dishTitle: view.recipe.titleEn,
                                metaLine: meta,
                                dayTypeBadge: view.meal.dayType == 'regular'
                                    ? null
                                    : view.meal.dayType.toUpperCase(),
                                isLocked: view.meal.isLocked,
                                onTap: () =>
                                    _assignOrReplace(slot, existing: view),
                                trailingAction: PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert_rounded),
                                  onSelected: (action) {
                                    if (action == 'replace') {
                                      _assignOrReplace(slot, existing: view);
                                    } else if (action == 'done') {
                                      _markCompleted(view);
                                    } else if (action == 'remove') {
                                      _removeMeal(view);
                                    }
                                  },
                                  itemBuilder: (_) => <PopupMenuEntry<String>>[
                                    const PopupMenuItem(
                                      value: 'replace',
                                      child: Text('Replace meal'),
                                    ),
                                    if (!view.meal.isCompleted)
                                      const PopupMenuItem(
                                        value: 'done',
                                        child: Text('Mark completed'),
                                      ),
                                    PopupMenuItem(
                                      value: 'remove',
                                      child: Text(
                                        'Remove',
                                        style: TextStyle(
                                          color: context.colorScheme.error,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: AppSpacing.md),
                          if (_meals.isEmpty)
                            Container(
                              padding: AppSpacing.cardPadding,
                              decoration: BoxDecoration(
                                color: colors.aubergineSurface,
                                borderRadius: AppRadius.borderMd,
                                border: Border.all(
                                  color: AppColors.champagneGold
                                      .withValues(alpha: 0.4),
                                ),
                              ),
                              child: Text(
                                'Tap any meal slot above to pick a recipe, or '
                                'use the Auto-Generate button to build a '
                                'rule-based seven-day plan.',
                                style: context.textTheme.bodySmall,
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
