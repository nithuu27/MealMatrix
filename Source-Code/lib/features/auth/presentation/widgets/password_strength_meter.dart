import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/auth_validators.dart';

/// Visual 4-segment password strength indicator aligned with MealMatrix tokens.
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({super.key, required this.evaluation});

  final PasswordEvaluation evaluation;

  String _label(PasswordStrength strength) {
    switch (strength) {
      case PasswordStrength.empty:
        return 'Enter a strong password';
      case PasswordStrength.weak:
        return 'Weak';
      case PasswordStrength.fair:
        return 'Fair';
      case PasswordStrength.strong:
        return 'Strong';
      case PasswordStrength.veryStrong:
        return 'Very strong';
    }
  }

  Color _color(BuildContext context, PasswordStrength strength) {
    final MealMatrixColors colors = context.mealColors;
    switch (strength) {
      case PasswordStrength.empty:
        return colors.subtleDivider;
      case PasswordStrength.weak:
        return context.colorScheme.error;
      case PasswordStrength.fair:
        return colors.warning;
      case PasswordStrength.strong:
        return AppColors.champagneGold;
      case PasswordStrength.veryStrong:
        return colors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;
    final int filled = evaluation.scoreOutOfFour;
    final Color activeColor = _color(context, evaluation.strength);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: List<Widget>.generate(4, (index) {
            final bool active = index < filled;
            return Expanded(
              child: AnimatedContainer(
                duration: AppMotion.fast,
                height: 5,
                margin: EdgeInsets.only(right: index < 3 ? 6 : 0),
                decoration: BoxDecoration(
                  color: active ? activeColor : colors.subtleDivider,
                  borderRadius: AppRadius.borderPill,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Text(
                'Strength: ${_label(evaluation.strength)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textTheme.labelSmall?.copyWith(
                  color: evaluation.strength == PasswordStrength.empty
                      ? colors.textMuted
                      : activeColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: 4,
          children: [
            _RuleChip(label: '8+ chars', met: evaluation.hasMinLength),
            _RuleChip(label: 'Upper & lower', met: evaluation.hasUppercase && evaluation.hasLowercase),
            _RuleChip(label: 'Number', met: evaluation.hasDigit),
            _RuleChip(label: 'Symbol', met: evaluation.hasSpecial),
          ],
        ),
      ],
    );
  }
}

class _RuleChip extends StatelessWidget {
  const _RuleChip({required this.label, required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          met ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
          size: 13,
          color: met ? colors.success : colors.textMuted,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: context.textTheme.labelSmall?.copyWith(
            color: met ? colors.textPrimary : colors.textMuted,
          ),
        ),
      ],
    );
  }
}
