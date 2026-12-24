import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/responsive_layout.dart';

/// Metadata describing one primary destination in MealMatrix navigation.
@immutable
class MmNavDestination {
  const MmNavDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Official five-tab navigation layout: Home, Planner, Shopping, Cooking, Family.
const List<MmNavDestination> kMealMatrixDestinations = <MmNavDestination>[
  MmNavDestination(
    label: 'Home',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
  ),
  MmNavDestination(
    label: 'Planner',
    icon: Icons.calendar_month_outlined,
    selectedIcon: Icons.calendar_month_rounded,
  ),
  MmNavDestination(
    label: 'Shopping',
    icon: Icons.shopping_bag_outlined,
    selectedIcon: Icons.shopping_bag_rounded,
  ),
  MmNavDestination(
    label: 'Cooking',
    icon: Icons.soup_kitchen_outlined,
    selectedIcon: Icons.soup_kitchen_rounded,
  ),
  MmNavDestination(
    label: 'Family',
    icon: Icons.groups_outlined,
    selectedIcon: Icons.groups_rounded,
  ),
];

/// Responsive navigation shell preserving tab state via [IndexedStack].
///
/// - Phones & compact windows (`< 960dp`): Material 3 bottom [NavigationBar].
/// - Tablets & Flutter Web (`>= 960dp`): Material 3 side [NavigationRail].
class MmNavigationShell extends StatelessWidget {
  const MmNavigationShell({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.pages,
    this.railLeading,
    this.railTrailing,
  }) : assert(
          pages.length == 5,
          'MealMatrix navigation requires exactly 5 destination pages.',
        );

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<Widget> pages;
  final Widget? railLeading;
  final Widget? railTrailing;

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;
    final bool useRail = context.isExpanded;

    final Widget body = IndexedStack(
      index: currentIndex,
      children: pages,
    );

    if (useRail) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: currentIndex,
              onDestinationSelected: onDestinationSelected,
              labelType: NavigationRailLabelType.all,
              minWidth: 84,
              leading: railLeading ??
                  Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.md,
                      bottom: AppSpacing.lg,
                    ),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.aubergine,
                        borderRadius: AppRadius.borderMd,
                        border: Border.all(
                          color: AppColors.champagneGold.withValues(alpha: 0.6),
                        ),
                      ),
                      child: const Icon(
                        Icons.restaurant_menu_rounded,
                        color: AppColors.champagneGold,
                        size: 22,
                      ),
                    ),
                  ),
              trailing: railTrailing,
              destinations: kMealMatrixDestinations
                  .map(
                    (d) => NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: Text(d.label),
                    ),
                  )
                  .toList(growable: false),
            ),
            VerticalDivider(width: 1, color: colors.subtleDivider),
            Expanded(child: body),
          ],
        ),
      );
    }

    return Scaffold(
      body: body,
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.subtleDivider)),
        ),
        child: NavigationBar(
          selectedIndex: currentIndex,
          onDestinationSelected: onDestinationSelected,
          destinations: kMealMatrixDestinations
              .map(
                (d) => NavigationDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selectedIcon),
                  label: d.label,
                ),
              )
              .toList(growable: false),
        ),
      ),
    );
  }
}
