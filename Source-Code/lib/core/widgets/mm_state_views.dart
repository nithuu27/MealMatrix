import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../theme/app_theme.dart';
import 'mm_buttons.dart';

/// Polished empty state placeholder for lists, calendars & search results.
class MmEmptyState extends StatelessWidget {
  const MmEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onActionTap,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: colors.aubergineSurface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.champagneGold.withValues(alpha: 0.45),
                  ),
                ),
                child: Icon(
                  icon,
                  size: 32,
                  color: colors.goldOnSurfaceText,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                title,
                textAlign: TextAlign.center,
                style: context.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                message,
                textAlign: TextAlign.center,
                style: context.textTheme.bodyMedium,
              ),
              if (actionLabel != null && onActionTap != null) ...[
                const SizedBox(height: AppSpacing.lg),
                MmPrimaryButton(
                  label: actionLabel!,
                  onPressed: onActionTap,
                  fullWidth: false,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Branded loading indicator with optional caption.
class MmLoadingState extends StatelessWidget {
  const MmLoadingState({super.key, this.message = 'Loading...'});

  final String message;

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 34,
              height: 34,
              child: CircularProgressIndicator(
                strokeWidth: 2.8,
                color: context.isDarkMode
                    ? AppColors.champagneGold
                    : AppColors.aubergine,
                backgroundColor: colors.subtleDivider,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

/// Subtle animated skeleton placeholder surface for loading cards.
class MmSkeletonBox extends StatefulWidget {
  const MmSkeletonBox({
    super.key,
    required this.height,
    this.width = double.infinity,
    this.borderRadius = AppRadius.borderMd,
  });

  final double height;
  final double width;
  final BorderRadius borderRadius;

  @override
  State<MmSkeletonBox> createState() => _MmSkeletonBoxState();
}

class _MmSkeletonBoxState extends State<MmSkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final Color? fill = Color.lerp(
          colors.shimmerBase,
          colors.shimmerHighlight,
          _controller.value,
        );
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: widget.borderRadius,
          ),
        );
      },
    );
  }
}

/// Consistent floating SnackBar feedback helpers (success, error, info).
abstract final class MmFeedback {
  static void showSuccess(BuildContext context, String message) {
    _show(
      context,
      message: message,
      icon: Icons.check_circle_outline_rounded,
      iconColor: AppColors.champagneGoldLight,
    );
  }

  static void showError(BuildContext context, String message) {
    _show(
      context,
      message: message,
      icon: Icons.error_outline_rounded,
      iconColor: AppColors.errorDark,
    );
  }

  static void showInfo(BuildContext context, String message) {
    _show(
      context,
      message: message,
      icon: Icons.info_outline_rounded,
      iconColor: AppColors.warmStone,
    );
  }

  static void _show(
    BuildContext context, {
    required String message,
    required IconData icon,
    required Color iconColor,
  }) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}
