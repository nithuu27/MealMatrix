import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/domain/admin_account.dart';
import '../domain/dashboard_summary.dart';

/// Callbacks connecting every dashboard control to its real destination screen.
class DashboardNavigationCallbacks {
  const DashboardNavigationCallbacks({
    required this.onOpenPlanner,
    required this.onOpenPlannerDay,
    required this.onOpenShopping,
    required this.onOpenCooking,
    required this.onOpenFamily,
    required this.onOpenNutrition,
    required this.onOpenBudget,
    required this.onOpenAddRecipe,
    required this.onOpenProfile,
    required this.onOpenNotifications,
    required this.onOpenSettings,
  });

  final VoidCallback onOpenPlanner;
  final ValueChanged<int> onOpenPlannerDay;
  final VoidCallback onOpenShopping;
  final VoidCallback onOpenCooking;
  final VoidCallback onOpenFamily;
  final VoidCallback onOpenNutrition;
  final VoidCallback onOpenBudget;
  final VoidCallback onOpenAddRecipe;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenSettings;
}

/// Commercial-grade Admin Dashboard backed strictly by live database records.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    super.key,
    required this.admin,
    required this.dataLoader,
    required this.callbacks,
    this.logoAssetPath,
    this.notificationCount = 0,
    this.refreshNotifier,
  });

  final AdminAccount admin;
  final DashboardDataLoader dataLoader;
  final DashboardNavigationCallbacks callbacks;
  final String? logoAssetPath;
  final int notificationCount;
  final Listenable? refreshNotifier;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  DashboardSnapshot? _snapshot;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    widget.refreshNotifier?.addListener(_refresh);
    _refresh();
  }

  @override
  void didUpdateWidget(covariant AdminDashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshNotifier != widget.refreshNotifier) {
      oldWidget.refreshNotifier?.removeListener(_refresh);
      widget.refreshNotifier?.addListener(_refresh);
    }
    if (oldWidget.admin.id != widget.admin.id) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    try {
      final DashboardSnapshot snap = await widget.dataLoader.load(
        adminId: widget.admin.id,
        adminName: widget.admin.fullName,
      );
      if (!mounted) return;
      setState(() {
        _snapshot = snap;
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

  @override
  void dispose() {
    widget.refreshNotifier?.removeListener(_refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: MmLoadingState(message: 'Loading your household overview...'),
      );
    }
    if (_error != null || _snapshot == null) {
      return Scaffold(
        body: MmEmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Could Not Load Dashboard',
          message: 'Please try refreshing to load your latest saved records.',
          actionLabel: 'Retry',
          onActionTap: () {
            setState(() => _loading = true);
            _refresh();
          },
        ),
      );
    }

    final DashboardSnapshot snap = _snapshot!;
    final String currency = snap.budget.currencyCode;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: context.isDarkMode
              ? AppColors.champagneGold
              : AppColors.aubergine,
          onRefresh: _refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: MmResponsiveContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _DashboardHeader(
                    snap: snap,
                    logoAssetPath: widget.logoAssetPath,
                    notificationCount: widget.notificationCount,
                    callbacks: widget.callbacks,
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // ── 6 Real-Data Summary Cards ────────────────────────────
                  _SummaryCardGrid(snap: snap, currency: currency),
                  const SizedBox(height: AppSpacing.xl),

                  // ── Quick Actions ────────────────────────────────────────
                  const MmSectionHeading(
                    title: 'Quick Actions',
                    subtitle: 'Jump straight into planning, cooking or budgets',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _QuickActionsGrid(callbacks: widget.callbacks),
                  const SizedBox(height: AppSpacing.xl),

                  // ── Today's Meals ────────────────────────────────────────
                  MmSectionHeading(
                    title: "Today's Meals",
                    subtitle: snap.dateLabel,
                    actionLabel: 'View All Meals',
                    onActionTap: widget.callbacks.onOpenPlanner,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _TodayMealsSection(
                    snap: snap,
                    onOpenPlanner: widget.callbacks.onOpenPlanner,
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // ── 7-Day Weekly Preview ─────────────────────────────────
                  MmSectionHeading(
                    title: 'Weekly Meal Preview',
                    subtitle: '${snap.weeklyPlannedCount} of 21 slots planned',
                    actionLabel: 'Open Planner',
                    onActionTap: widget.callbacks.onOpenPlanner,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _WeeklyPreviewStrip(
                    days: snap.weeklyPreview,
                    onDayTap: widget.callbacks.onOpenPlannerDay,
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // ── Family, Shopping, Nutrition & Budget Cards ───────────
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final bool twoColumn = constraints.maxWidth >= 720;
                      final List<Widget> sections = <Widget>[
                        _FamilyOverviewCard(
                          snap: snap,
                          onManageFamily: widget.callbacks.onOpenFamily,
                        ),
                        _ShoppingOverviewCard(
                          snap: snap,
                          currency: currency,
                          onViewShopping: widget.callbacks.onOpenShopping,
                        ),
                        _NutritionOverviewCard(
                          snap: snap,
                          onViewNutrition: widget.callbacks.onOpenNutrition,
                        ),
                        _BudgetOverviewCard(
                          snap: snap,
                          currency: currency,
                          onManageBudget: widget.callbacks.onOpenBudget,
                        ),
                      ];

                      if (!twoColumn) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: sections
                              .map(
                                (w) => Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.md,
                                  ),
                                  child: w,
                                ),
                              )
                              .toList(growable: false),
                        );
                      }

                      return Column(
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: sections[0]),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(child: sections[1]),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: sections[2]),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(child: sections[3]),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({
    required this.snap,
    required this.logoAssetPath,
    required this.notificationCount,
    required this.callbacks,
  });

  final DashboardSnapshot snap;
  final String? logoAssetPath;
  final int notificationCount;
  final DashboardNavigationCallbacks callbacks;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: AppSpacing.cardPaddingLg,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.aubergine, AppColors.aubergineDeep],
        ),
        borderRadius: AppRadius.borderXl,
        border: Border.all(
          color: AppColors.champagneGold.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          MmOfficialLogo(
            assetPath: logoAssetPath ?? MmOfficialLogo.defaultAssetPath,
            width: 48,
            height: 48,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  snap.greeting,
                  style: context.textTheme.labelMedium?.copyWith(
                    color: AppColors.champagneGoldLight,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Welcome back, ${snap.adminName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.headlineSmall?.copyWith(
                    color: AppColors.white,
                  ),
                ),
                Text(
                  snap.dateLabel,
                  style: context.textTheme.bodySmall?.copyWith(
                    color: AppColors.warmStone,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: callbacks.onOpenNotifications,
            icon: MmNotificationBadge(
              count: notificationCount,
              child: const Icon(
                Icons.notifications_outlined,
                color: AppColors.warmStoneLight,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: callbacks.onOpenSettings,
            icon: const Icon(
              Icons.settings_outlined,
              color: AppColors.warmStoneLight,
            ),
          ),
          InkWell(
            onTap: callbacks.onOpenProfile,
            customBorder: const CircleBorder(),
            child: MmProfileAvatar(
              name: snap.adminName,
              size: 38,
              showGoldRing: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCardGrid extends StatelessWidget {
  const _SummaryCardGrid({required this.snap, required this.currency});

  final DashboardSnapshot snap;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final String weeklyPct =
        '${((snap.weeklyPlannedCount / 21) * 100).round()}%';

    final List<Widget> cards = <Widget>[
      MmDashboardCard(
        title: 'Family Members',
        value: snap.members.length.toString(),
        subtitle: snap.family?.name ?? 'No family created yet',
        icon: Icons.groups_outlined,
        variant: MmCardVariant.accent,
      ),
      MmDashboardCard(
        title: "Today's Meals",
        value: '${snap.todayPlannedCount} / 3',
        subtitle: snap.todayPlannedCount == 0
            ? 'Nothing scheduled today'
            : 'Breakfast, lunch & dinner',
        icon: Icons.restaurant_outlined,
      ),
      MmDashboardCard(
        title: 'Weekly Progress',
        value: weeklyPct,
        subtitle: '${snap.weeklyPlannedCount} of 21 slots planned',
        icon: Icons.calendar_month_outlined,
        variant: MmCardVariant.tonal,
      ),
      MmDashboardCard(
        title: 'Shopping Pending',
        value: snap.shopping.pendingItems.toString(),
        subtitle: snap.shopping.totalItems == 0
            ? 'No shopping items yet'
            : '${snap.shopping.completedItems} of ${snap.shopping.totalItems} done',
        icon: Icons.shopping_bag_outlined,
      ),
      MmDashboardCard(
        title: 'Monthly Budget',
        value: snap.budget.hasBudget
            ? DashboardDataLoader.formatMoney(
                snap.budget.monthlyLimitMinor,
                currency,
              )
            : 'Not set',
        subtitle: snap.budget.hasBudget
            ? 'Configured monthly limit'
            : 'Set a budget target',
        icon: Icons.account_balance_wallet_outlined,
      ),
      MmDashboardCard(
        title: 'Remaining Budget',
        value: snap.budget.hasBudget
            ? DashboardDataLoader.formatMoney(
                snap.budget.remainingMinor,
                currency,
              )
            : '—',
        subtitle: snap.budget.isOverBudget
            ? 'Over monthly limit'
            : (snap.budget.hasBudget ? 'Available this month' : 'No budget record'),
        icon: Icons.savings_outlined,
        variant: snap.budget.isOverBudget
            ? MmCardVariant.tonal
            : MmCardVariant.standard,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final int crossAxisCount = constraints.maxWidth >= 960
            ? 3
            : (constraints.maxWidth >= 520 ? 2 : 1);
        final double gap = AppSpacing.sm;
        final double cardWidth =
            (constraints.maxWidth - gap * (crossAxisCount - 1)) /
                crossAxisCount;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: cards
              .map((c) => SizedBox(width: cardWidth, child: c))
              .toList(growable: false),
        );
      },
    );
  }
}

class _QuickActionsGrid extends StatelessWidget {
  const _QuickActionsGrid({required this.callbacks});

  final DashboardNavigationCallbacks callbacks;

  @override
  Widget build(BuildContext context) {
    final List<({String label, IconData icon, VoidCallback onTap})> actions = [
      (
        label: 'Weekly Plan',
        icon: Icons.calendar_today_outlined,
        onTap: callbacks.onOpenPlanner,
      ),
      (
        label: 'Add Recipe',
        icon: Icons.menu_book_outlined,
        onTap: callbacks.onOpenAddRecipe,
      ),
      (
        label: 'Manage Family',
        icon: Icons.groups_outlined,
        onTap: callbacks.onOpenFamily,
      ),
      (
        label: 'Shopping List',
        icon: Icons.shopping_cart_outlined,
        onTap: callbacks.onOpenShopping,
      ),
      (
        label: 'Cooking Assist',
        icon: Icons.soup_kitchen_outlined,
        onTap: callbacks.onOpenCooking,
      ),
      (
        label: 'Budget',
        icon: Icons.account_balance_wallet_outlined,
        onTap: callbacks.onOpenBudget,
      ),
    ];

    final MealMatrixColors colors = context.mealColors;

    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: actions
          .map(
            (action) => ActionChip(
              avatar: Icon(
                action.icon,
                size: 18,
                color: colors.goldOnSurfaceText,
              ),
              label: Text(action.label),
              onPressed: action.onTap,
            ),
          )
          .toList(growable: false),
    );
  }
}

class _TodayMealsSection extends StatelessWidget {
  const _TodayMealsSection({
    required this.snap,
    required this.onOpenPlanner,
  });

  final DashboardSnapshot snap;
  final VoidCallback onOpenPlanner;

  @override
  Widget build(BuildContext context) {
    if (snap.todayPlannedCount == 0) {
      return Card(
        child: MmEmptyState(
          icon: Icons.restaurant_menu_outlined,
          title: 'No Meals Planned Today',
          message:
              'Schedule breakfast, lunch and dinner in the Weekly Planner to '
              'track nutrition and shopping.',
          actionLabel: 'Open Weekly Planner',
          onActionTap: onOpenPlanner,
        ),
      );
    }

    return Column(
      children: snap.todayMeals.map((slot) {
        final String slotName =
            slot.slot[0].toUpperCase() + slot.slot.substring(1);
        final String dishTitle =
            slot.recipe?.titleEn ?? (slot.isPlanned ? 'Assigned meal' : 'Not planned yet');
        final String meta = slot.isPlanned
            ? '${slot.meal!.servings} servings • '
                '${slot.meal!.isCompleted ? "Completed" : "Planned"}'
            : 'Tap to assign a recipe';

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: MmMealCard(
            slotLabel: slotName,
            dishTitle: dishTitle,
            metaLine: meta,
            dayTypeBadge: slot.meal?.dayType == 'regular'
                ? null
                : slot.meal?.dayType.toUpperCase(),
            isLocked: slot.meal?.isLocked ?? false,
            onTap: onOpenPlanner,
          ),
        );
      }).toList(growable: false),
    );
  }
}

class _WeeklyPreviewStrip extends StatelessWidget {
  const _WeeklyPreviewStrip({required this.days, required this.onDayTap});

  final List<DashboardDayPreview> days;
  final ValueChanged<int> onDayTap;

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: days.map((day) {
          final bool complete = day.plannedCount == 3;
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: InkWell(
              borderRadius: AppRadius.borderMd,
              onTap: () => onDayTap(day.dayIndex),
              child: Container(
                width: 84,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: complete
                      ? colors.aubergineSurface
                      : (context.isDarkMode
                          ? AppColors.darkSurfaceElevated
                          : AppColors.white),
                  borderRadius: AppRadius.borderMd,
                  border: Border.all(
                    color: complete
                        ? AppColors.champagneGold
                        : colors.cardBorder,
                  ),
                ),
                child: Column(
                  children: [
                    Text(day.label, style: context.textTheme.labelMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _SlotDot(planned: day.hasBreakfast, label: 'B'),
                        const SizedBox(width: 4),
                        _SlotDot(planned: day.hasLunch, label: 'L'),
                        const SizedBox(width: 4),
                        _SlotDot(planned: day.hasDinner, label: 'D'),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '${day.plannedCount}/3',
                      style: context.textTheme.labelSmall?.copyWith(
                        color: complete
                            ? colors.goldOnSurfaceText
                            : colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }
}

class _SlotDot extends StatelessWidget {
  const _SlotDot({required this.planned, required this.label});

  final bool planned;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 16,
      height: 16,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: planned
            ? (context.isDarkMode ? AppColors.champagneGold : AppColors.aubergine)
            : context.mealColors.subtleDivider,
        shape: BoxShape.circle,
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 8.5,
          fontWeight: FontWeight.w700,
          color: planned
              ? (context.isDarkMode ? AppColors.aubergineDeep : AppColors.white)
              : context.mealColors.textMuted,
        ),
      ),
    );
  }
}

class _FamilyOverviewCard extends StatelessWidget {
  const _FamilyOverviewCard({
    required this.snap,
    required this.onManageFamily,
  });

  final DashboardSnapshot snap;
  final VoidCallback onManageFamily;

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;

    return Card(
      child: Padding(
        padding: AppSpacing.cardPaddingLg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MmSectionHeading(
              title: snap.family?.name ?? 'Family Overview',
              subtitle: '${snap.members.length} active members',
              actionLabel: 'Manage Family',
              onActionTap: onManageFamily,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (snap.members.isEmpty)
              Text(
                'Add your household and members to personalize meals and '
                'allergy protection.',
                style: context.textTheme.bodyMedium,
              )
            else ...[
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: snap.members
                    .take(6)
                    .map((m) => MmProfileAvatar(name: m.name, size: 36))
                    .toList(growable: false),
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  ...snap.dietCounts.entries.map(
                    (e) => Chip(label: Text('${e.key}: ${e.value}')),
                  ),
                  if (snap.totalAllergies > 0)
                    Chip(
                      avatar: Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: context.colorScheme.error,
                      ),
                      label: Text('${snap.totalAllergies} allergy alert(s)'),
                      backgroundColor: colors.warningContainer,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ShoppingOverviewCard extends StatelessWidget {
  const _ShoppingOverviewCard({
    required this.snap,
    required this.currency,
    required this.onViewShopping,
  });

  final DashboardSnapshot snap;
  final String currency;
  final VoidCallback onViewShopping;

  @override
  Widget build(BuildContext context) {
    final DashboardShoppingSummary s = snap.shopping;

    return Card(
      child: Padding(
        padding: AppSpacing.cardPaddingLg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MmSectionHeading(
              title: 'Shopping Overview',
              subtitle: s.totalItems == 0
                  ? 'No list generated yet'
                  : '${s.pendingItems} pending • ${s.completedItems} done',
              actionLabel: 'View List',
              onActionTap: onViewShopping,
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _MiniStat(label: 'Total', value: '${s.totalItems}'),
                _MiniStat(label: 'Done', value: '${s.completedItems}'),
                _MiniStat(
                  label: 'Est. Cost',
                  value: s.estimatedCostMinor > 0
                      ? DashboardDataLoader.formatMoney(
                          s.estimatedCostMinor,
                          currency,
                        )
                      : '—',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _NutritionOverviewCard extends StatelessWidget {
  const _NutritionOverviewCard({
    required this.snap,
    required this.onViewNutrition,
  });

  final DashboardSnapshot snap;
  final VoidCallback onViewNutrition;

  @override
  Widget build(BuildContext context) {
    final DashboardNutritionSummary n = snap.nutrition;

    return Card(
      child: Padding(
        padding: AppSpacing.cardPaddingLg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MmSectionHeading(
              title: 'Nutrition Overview',
              subtitle: n.hasAnyData
                  ? 'Estimated from ${n.mealsWithData} of ${n.totalPlannedMeals} planned meals'
                  : 'Unavailable — add recipes with macro data',
              actionLabel: 'View Nutrition',
              onActionTap: onViewNutrition,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (n.hasAnyData)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _MiniStat(label: 'Calories', value: '${n.totalCalories} kcal'),
                  _MiniStat(label: 'Protein', value: '${n.totalProteinG.round()}g'),
                  _MiniStat(label: 'Carbs', value: '${n.totalCarbsG.round()}g'),
                  _MiniStat(label: 'Fat', value: '${n.totalFatG.round()}g'),
                ],
              )
            else
              Text(
                'Assign recipes containing nutrition values to see weekly totals.',
                style: context.textTheme.bodyMedium,
              ),
          ],
        ),
      ),
    );
  }
}

class _BudgetOverviewCard extends StatelessWidget {
  const _BudgetOverviewCard({
    required this.snap,
    required this.currency,
    required this.onManageBudget,
  });

  final DashboardSnapshot snap;
  final String currency;
  final VoidCallback onManageBudget;

  @override
  Widget build(BuildContext context) {
    final DashboardBudgetSummary b = snap.budget;

    return Card(
      child: Padding(
        padding: AppSpacing.cardPaddingLg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MmSectionHeading(
              title: 'Budget Overview',
              subtitle: b.hasBudget
                  ? (b.isOverBudget ? 'Over budget' : 'Tracking within limit')
                  : 'No monthly budget configured yet',
              actionLabel: 'Manage Budget',
              onActionTap: onManageBudget,
            ),
            const SizedBox(height: AppSpacing.sm),
            if (b.hasBudget) ...[
              LinearProgressIndicator(
                value: b.usageRatio,
                minHeight: 8,
                borderRadius: AppRadius.borderPill,
                color: b.isOverBudget
                    ? context.colorScheme.error
                    : (context.isDarkMode
                        ? AppColors.champagneGold
                        : AppColors.aubergine),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _MiniStat(
                    label: 'Budget',
                    value: DashboardDataLoader.formatMoney(
                      b.monthlyLimitMinor,
                      currency,
                    ),
                  ),
                  _MiniStat(
                    label: 'Spent',
                    value: DashboardDataLoader.formatMoney(
                      b.spentMinor,
                      currency,
                    ),
                  ),
                  _MiniStat(
                    label: 'Remaining',
                    value: DashboardDataLoader.formatMoney(
                      b.remainingMinor,
                      currency,
                    ),
                  ),
                ],
              ),
            ] else
              Text(
                'Set a monthly budget to monitor grocery spending against your plan.',
                style: context.textTheme.bodyMedium,
              ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.textTheme.labelSmall),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.titleSmall,
          ),
        ],
      ),
    );
  }
}
