import 'dart:ui';
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../theme/app_theme.dart';

/// Visual surface style for [MmDashboardCard].
enum MmCardVariant { standard, tonal, accent, glass }

/// Premium reusable KPI/summary card for MealMatrix dashboards.
class MmDashboardCard extends StatelessWidget {
  const MmDashboardCard({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    this.icon,
    this.trailing,
    this.variant = MmCardVariant.standard,
    this.onTap,
  });

  final String title;
  final String value;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final MmCardVariant variant;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.isDarkMode;
    final MealMatrixColors colors = context.mealColors;

    final Color bg;
    final Color border;
    final Color titleColor;
    final Color valueColor;
    final Color subtitleColor;
    final Color iconBg;
    final Color iconFg;

    switch (variant) {
      case MmCardVariant.accent:
        bg = AppColors.aubergine;
        border = AppColors.champagneGold.withValues(alpha: 0.45);
        titleColor = AppColors.warmStone;
        valueColor = AppColors.white;
        subtitleColor = AppColors.champagneGoldLight;
        iconBg = AppColors.champagneGold.withValues(alpha: 0.18);
        iconFg = AppColors.champagneGoldLight;
        break;
      case MmCardVariant.tonal:
        bg = colors.warmStoneSurface;
        border = colors.cardBorder;
        titleColor = colors.textSecondary;
        valueColor = colors.textPrimary;
        subtitleColor = colors.goldOnSurfaceText;
        iconBg = isDark ? AppColors.aubergine : AppColors.white;
        iconFg = isDark ? AppColors.champagneGold : AppColors.aubergine;
        break;
      case MmCardVariant.glass:
        bg = colors.glassFill;
        border = colors.glassBorder;
        titleColor = colors.textSecondary;
        valueColor = colors.textPrimary;
        subtitleColor = colors.textMuted;
        iconBg = colors.goldContainer;
        iconFg = colors.goldOnSurfaceText;
        break;
      case MmCardVariant.standard:
        bg = isDark ? AppColors.darkSurfaceElevated : AppColors.white;
        border = colors.cardBorder;
        titleColor = colors.textSecondary;
        valueColor = colors.textPrimary;
        subtitleColor = colors.textMuted;
        iconBg = colors.aubergineSurface;
        iconFg = isDark ? AppColors.champagneGold : AppColors.aubergine;
        break;
    }

    Widget cardBody = Padding(
      padding: AppSpacing.cardPaddingLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: AppRadius.borderSm,
                  ),
                  child: Icon(icon, size: 20, color: iconFg),
                ),
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelMedium?.copyWith(
                    color: titleColor,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.headlineLarge?.copyWith(
              color: valueColor,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xxs),
            Text(
              subtitle!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.textTheme.bodySmall?.copyWith(
                color: subtitleColor,
              ),
            ),
          ],
        ],
      ),
    );

    if (variant == MmCardVariant.glass) {
      cardBody = ClipRRect(
        borderRadius: AppRadius.borderLg,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: cardBody,
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.borderLg,
        border: Border.all(color: border),
        boxShadow: isDark ? AppShadows.cardDark : AppShadows.cardLight,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.borderLg,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.borderLg,
          child: cardBody,
        ),
      ),
    );
  }
}

/// Consistent section heading with optional subtitle and trailing action button.
class MmSectionHeading extends StatelessWidget {
  const MmSectionHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onActionTap,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.headlineSmall,
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.bodySmall,
                ),
              ],
            ],
          ),
        ),
        if (actionLabel != null && onActionTap != null)
          TextButton(
            onPressed: onActionTap,
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}
