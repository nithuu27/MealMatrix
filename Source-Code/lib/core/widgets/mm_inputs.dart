import 'package:flutter/material.dart';
import '../constants/app_spacing.dart';
import '../theme/app_theme.dart';

/// Standard styled text field following the MealMatrix Material 3 theme.
class MmTextField extends StatelessWidget {
  const MmTextField({
    super.key,
    required this.label,
    this.controller,
    this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.onChanged,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.enabled = true,
    this.autofocus = false,
  });

  final String label;
  final TextEditingController? controller;
  final String? hintText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final bool enabled;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      autofocus: autofocus,
      maxLines: maxLines,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      validator: validator,
      onChanged: onChanged,
      style: context.textTheme.bodyLarge,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 20) : null,
        suffixIcon: suffixIcon,
      ),
    );
  }
}

/// Password input field with accessible show/hide visibility toggle.
class MmPasswordField extends StatefulWidget {
  const MmPasswordField({
    super.key,
    this.label = 'Password',
    this.controller,
    this.hintText,
    this.validator,
    this.onChanged,
    this.textInputAction,
    this.enabled = true,
  });

  final String label;
  final TextEditingController? controller;
  final String? hintText;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final bool enabled;

  @override
  State<MmPasswordField> createState() => _MmPasswordFieldState();
}

class _MmPasswordFieldState extends State<MmPasswordField> {
  bool _obscured = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      enabled: widget.enabled,
      obscureText: _obscured,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: widget.textInputAction,
      validator: widget.validator,
      onChanged: widget.onChanged,
      style: context.textTheme.bodyLarge,
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hintText,
        prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
        suffixIcon: IconButton(
          tooltip: _obscured ? 'Show password' : 'Hide password',
          onPressed: () => setState(() => _obscured = !_obscured),
          icon: Icon(
            _obscured
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            size: 20,
          ),
        ),
      ),
    );
  }
}

/// Reusable rounded search bar with optional filter action and clear control.
class MmSearchBar extends StatelessWidget {
  const MmSearchBar({
    super.key,
    this.controller,
    this.hintText = 'Search recipes, ingredients...',
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.onFilterTap,
    this.hasActiveFilters = false,
  });

  final TextEditingController? controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onClear;
  final VoidCallback? onFilterTap;
  final bool hasActiveFilters;

  @override
  Widget build(BuildContext context) {
    final MealMatrixColors colors = context.mealColors;

    final Widget searchField = controller != null
        ? ListenableBuilder(
            listenable: controller!,
            builder: (context, child) =>
                _buildField(context, colors, controller!.text.isNotEmpty),
          )
        : _buildField(context, colors, false);

    return Row(
      children: [
        Expanded(child: searchField),
        if (onFilterTap != null) ...[
          const SizedBox(width: AppSpacing.xs),
          Material(
            color: hasActiveFilters
                ? context.colorScheme.primary
                : colors.warmStoneSurface,
            borderRadius: AppRadius.borderPill,
            child: InkWell(
              onTap: onFilterTap,
              borderRadius: AppRadius.borderPill,
              child: SizedBox(
                width: AppSpacing.minTouchTarget,
                height: AppSpacing.minTouchTarget,
                child: Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: hasActiveFilters
                      ? context.colorScheme.onPrimary
                      : colors.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildField(
    BuildContext context,
    MealMatrixColors colors,
    bool showClear,
  ) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      textInputAction: TextInputAction.search,
      style: context.textTheme.bodyLarge,
      decoration: InputDecoration(
        hintText: hintText,
        prefixIcon: const Icon(Icons.search_rounded, size: 21),
        suffixIcon: showClear
            ? IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close_rounded, size: 19),
                onPressed: () {
                  controller?.clear();
                  onClear?.call();
                  onChanged?.call('');
                },
              )
            : null,
        border: const OutlineInputBorder(
          borderRadius: AppRadius.borderPill,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderPill,
          borderSide: BorderSide(color: colors.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderPill,
          borderSide: BorderSide(
            color: context.colorScheme.primary,
            width: 1.5,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
      ),
    );
  }
}
