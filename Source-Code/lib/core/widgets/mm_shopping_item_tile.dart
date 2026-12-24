import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../theme/app_theme.dart';

/// Reusable shopping list row with accessible check toggle, quantity & cost.
class MmShoppingItemTile extends StatelessWidget {
  const MmShoppingItemTile({
    super.key,
    required this.name,
    required this.quantityLabel,
    required this.isChecked,
    required this.onChanged,
    this.categoryLabel,
    this.costLabel,
    this.onTap,
  });

  final String name;
  final String quantityLabel;
  final bool isChecked;
  final ValueChanged<bool> onChanged;
  final String? categoryLabel;
  final String? costLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;

    return Material(
      color: isChecked
          ? colors.warmStoneSurface.withValues(alpha: 0.65)
          : (context.isDarkMode
              ? AppColors.darkSurfaceElevated
              : AppColors.white),
      borderRadius: AppRadius.borderMd,
      child: InkWell(
        onTap: onTap ?? () => onChanged(!isChecked),
        borderRadius: AppRadius.borderMd,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.borderMd,
            border: Border.all(
              color: isChecked ? colors.subtleDivider : colors.cardBorder,
            ),
          ),
          child: Row(
            children: [
              Checkbox(
                value: isChecked,
                onChanged: (value) => onChanged(value ?? false),
                activeColor: context.isDarkMode
                    ? AppColors.champagneGold
                    : AppColors.aubergine,
                checkColor: context.isDarkMode
                    ? AppColors.aubergineDeep
                    : AppColors.white,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(5)),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textTheme.titleMedium?.copyWith(
                        decoration:
                            isChecked ? TextDecoration.lineThrough : null,
                        color:
                            isChecked ? colors.textMuted : colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          quantityLabel,
                          style: context.textTheme.bodySmall,
                        ),
                        if (categoryLabel != null &&
                            categoryLabel!.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: colors.aubergineSurface,
                              borderRadius: AppRadius.borderPill,
                            ),
                            child: Text(
                              categoryLabel!,
                              style: context.textTheme.labelSmall,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (costLabel != null && costLabel!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  child: Text(
                    costLabel!,
                    style: context.textTheme.titleSmall?.copyWith(
                      color: isChecked
                          ? colors.textMuted
                          : colors.goldOnSurfaceText,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
