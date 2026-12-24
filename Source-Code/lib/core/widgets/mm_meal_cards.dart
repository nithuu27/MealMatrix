import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../theme/app_theme.dart';

/// Elegant recipe card supporting optional image, tags, prep time & favorite slot.
class MmRecipeCard extends StatelessWidget {
  const MmRecipeCard({
    super.key,
    required this.title,
    this.subtitle,
    this.metaPrimary,
    this.metaSecondary,
    this.badgeLabel,
    this.imageAsset,
    this.isFavorite = false,
    this.onTap,
    this.onFavoriteToggle,
  });

  final String title;
  final String? subtitle;
  final String? metaPrimary;
  final String? metaSecondary;
  final String? badgeLabel;
  final String? imageAsset;
  final bool isFavorite;
  final VoidCallback? onTap;
  final VoidCallback? onFavoriteToggle;

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.isDarkMode;
    final MealMatrixColors colors = context.mealColors;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : AppColors.white,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: colors.cardBorder),
        boxShadow: isDark ? AppShadows.cardDark : AppShadows.cardLight,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.borderLg,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.borderLg,
          child: Padding(
            padding: AppSpacing.cardPadding,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RecipeThumb(imageAsset: imageAsset, colors: colors),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (badgeLabel != null && badgeLabel!.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colors.goldContainer,
                            borderRadius: AppRadius.borderPill,
                          ),
                          child: Text(
                            badgeLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textTheme.labelSmall?.copyWith(
                              color: colors.goldOnSurfaceText,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                      ],
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.titleMedium,
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodySmall,
                        ),
                      ],
                      if (metaPrimary != null || metaSecondary != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: 4,
                          children: [
                            if (metaPrimary != null)
                              Text(
                                metaPrimary!,
                                style: context.textTheme.labelSmall?.copyWith(
                                  color: colors.textSecondary,
                                ),
                              ),
                            if (metaSecondary != null)
                              Text(
                                metaSecondary!,
                                style: context.textTheme.labelSmall?.copyWith(
                                  color: colors.goldOnSurfaceText,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (onFavoriteToggle != null)
                  IconButton(
                    tooltip: isFavorite
                        ? 'Remove from favorites'
                        : 'Save to favorites',
                    onPressed: onFavoriteToggle,
                    icon: Icon(
                      isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: isFavorite
                          ? AppColors.champagneGold
                          : colors.textMuted,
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

class _RecipeThumb extends StatelessWidget {
  const _RecipeThumb({required this.imageAsset, required this.colors});

  final String? imageAsset;
  final MealMatrixColors colors;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.borderMd,
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: colors.aubergineSurface,
          borderRadius: AppRadius.borderMd,
        ),
        child: imageAsset != null
            ? Image.asset(
                imageAsset!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.restaurant_menu_rounded,
                  color: colors.goldOnSurfaceText,
                  size: 26,
                ),
              )
            : Icon(
                Icons.restaurant_menu_rounded,
                color: colors.goldOnSurfaceText,
                size: 26,
              ),
      ),
    );
  }
}

/// Compact scheduled meal card designed for daily & weekly planner views.
class MmMealCard extends StatelessWidget {
  const MmMealCard({
    super.key,
    required this.slotLabel,
    required this.dishTitle,
    this.metaLine,
    this.dayTypeBadge,
    this.isLocked = false,
    this.onTap,
    this.trailingAction,
  });

  final String slotLabel;
  final String dishTitle;
  final String? metaLine;
  final String? dayTypeBadge;
  final bool isLocked;
  final VoidCallback? onTap;
  final Widget? trailingAction;

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.isDarkMode;
    final MealMatrixColors colors = context.mealColors;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurfaceElevated : AppColors.white,
        borderRadius: AppRadius.borderMd,
        border: Border.all(
          color: isLocked ? AppColors.champagneGold : colors.cardBorder,
          width: isLocked ? 1.4 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.borderMd,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.borderMd,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isLocked
                        ? AppColors.champagneGold
                        : (isDark
                            ? AppColors.aubergineLight
                            : AppColors.aubergine),
                    borderRadius: AppRadius.borderPill,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            slotLabel.toUpperCase(),
                            style: context.textTheme.labelSmall?.copyWith(
                              color: colors.goldOnSurfaceText,
                              letterSpacing: 0.7,
                            ),
                          ),
                          if (dayTypeBadge != null) ...[
                            const SizedBox(width: AppSpacing.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: colors.aubergineSurface,
                                borderRadius: AppRadius.borderPill,
                              ),
                              child: Text(
                                dayTypeBadge!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textTheme.labelSmall,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        dishTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.titleMedium,
                      ),
                      if (metaLine != null && metaLine!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          metaLine!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                if (isLocked)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xxs),
                    child: Icon(
                      Icons.lock_rounded,
                      size: 16,
                      color: colors.goldOnSurfaceText,
                    ),
                  ),
                if (trailingAction != null) trailingAction!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
