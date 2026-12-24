import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import 'app_typography.dart';

/// Semantic MealMatrix palette extension attached to both Light & Dark themes.
@immutable
class MealMatrixColors extends ThemeExtension<MealMatrixColors> {
  const MealMatrixColors({
    required this.aubergineSurface,
    required this.warmStoneSurface,
    required this.cardBorder,
    required this.subtleDivider,
    required this.goldAccent,
    required this.goldOnSurfaceText,
    required this.goldContainer,
    required this.glassFill,
    required this.glassBorder,
    required this.success,
    required this.successContainer,
    required this.warning,
    required this.warningContainer,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.shimmerBase,
    required this.shimmerHighlight,
  });

  final Color aubergineSurface;
  final Color warmStoneSurface;
  final Color cardBorder;
  final Color subtleDivider;
  final Color goldAccent;
  final Color goldOnSurfaceText;
  final Color goldContainer;
  final Color glassFill;
  final Color glassBorder;
  final Color success;
  final Color successContainer;
  final Color warning;
  final Color warningContainer;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color shimmerBase;
  final Color shimmerHighlight;

  static const MealMatrixColors light = MealMatrixColors(
    aubergineSurface: AppColors.aubergineTint,
    warmStoneSurface: AppColors.warmStoneLight,
    cardBorder: AppColors.warmStoneBorder,
    subtleDivider: AppColors.warmStoneSoft,
    goldAccent: AppColors.champagneGold,
    goldOnSurfaceText: AppColors.champagneGoldText,
    goldContainer: AppColors.champagneGoldSoft,
    glassFill: Color(0xB8FFFFFF),
    glassBorder: Color(0x80D8D0C4),
    success: AppColors.successLight,
    successContainer: AppColors.successLightContainer,
    warning: AppColors.warningLight,
    warningContainer: AppColors.warningLightContainer,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    textMuted: AppColors.lightTextMuted,
    shimmerBase: AppColors.warmStoneSoft,
    shimmerHighlight: AppColors.warmStoneLight,
  );

  static const MealMatrixColors dark = MealMatrixColors(
    aubergineSurface: AppColors.darkSurfaceElevated,
    warmStoneSurface: AppColors.darkSurfaceHighest,
    cardBorder: AppColors.darkBorder,
    subtleDivider: AppColors.darkBorder,
    goldAccent: AppColors.champagneGold,
    goldOnSurfaceText: AppColors.champagneGoldLight,
    goldContainer: AppColors.warningDarkContainer,
    glassFill: Color(0xB8261F2C),
    glassBorder: Color(0x66C9A66B),
    success: AppColors.successDark,
    successContainer: AppColors.successDarkContainer,
    warning: AppColors.warningDark,
    warningContainer: AppColors.warningDarkContainer,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textMuted: AppColors.darkTextMuted,
    shimmerBase: AppColors.darkSurfaceElevated,
    shimmerHighlight: AppColors.darkSurfaceHighest,
  );

  @override
  MealMatrixColors copyWith({
    Color? aubergineSurface,
    Color? warmStoneSurface,
    Color? cardBorder,
    Color? subtleDivider,
    Color? goldAccent,
    Color? goldOnSurfaceText,
    Color? goldContainer,
    Color? glassFill,
    Color? glassBorder,
    Color? success,
    Color? successContainer,
    Color? warning,
    Color? warningContainer,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? shimmerBase,
    Color? shimmerHighlight,
  }) {
    return MealMatrixColors(
      aubergineSurface: aubergineSurface ?? this.aubergineSurface,
      warmStoneSurface: warmStoneSurface ?? this.warmStoneSurface,
      cardBorder: cardBorder ?? this.cardBorder,
      subtleDivider: subtleDivider ?? this.subtleDivider,
      goldAccent: goldAccent ?? this.goldAccent,
      goldOnSurfaceText: goldOnSurfaceText ?? this.goldOnSurfaceText,
      goldContainer: goldContainer ?? this.goldContainer,
      glassFill: glassFill ?? this.glassFill,
      glassBorder: glassBorder ?? this.glassBorder,
      success: success ?? this.success,
      successContainer: successContainer ?? this.successContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
    );
  }

  @override
  MealMatrixColors lerp(ThemeExtension<MealMatrixColors>? other, double t) {
    if (other is! MealMatrixColors) return this;
    return MealMatrixColors(
      aubergineSurface:
          Color.lerp(aubergineSurface, other.aubergineSurface, t)!,
      warmStoneSurface:
          Color.lerp(warmStoneSurface, other.warmStoneSurface, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      subtleDivider: Color.lerp(subtleDivider, other.subtleDivider, t)!,
      goldAccent: Color.lerp(goldAccent, other.goldAccent, t)!,
      goldOnSurfaceText:
          Color.lerp(goldOnSurfaceText, other.goldOnSurfaceText, t)!,
      goldContainer: Color.lerp(goldContainer, other.goldContainer, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      success: Color.lerp(success, other.success, t)!,
      successContainer:
          Color.lerp(successContainer, other.successContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      shimmerBase: Color.lerp(shimmerBase, other.shimmerBase, t)!,
      shimmerHighlight:
          Color.lerp(shimmerHighlight, other.shimmerHighlight, t)!,
    );
  }
}

/// Convenient BuildContext getters for MealMatrix theme tokens.
extension MealMatrixThemeContext on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  TextTheme get textTheme => Theme.of(this).textTheme;
  MealMatrixColors get mealColors =>
      Theme.of(this).extension<MealMatrixColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? MealMatrixColors.dark
          : MealMatrixColors.light);
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}

/// Complete Material 3 Light & Dark theme builder for MealMatrix.
abstract final class AppTheme {
  static ThemeData get light => _build(
        brightness: Brightness.light,
        colorScheme: const ColorScheme(
          brightness: Brightness.light,
          primary: AppColors.aubergine,
          onPrimary: AppColors.white,
          primaryContainer: AppColors.aubergineTint,
          onPrimaryContainer: AppColors.aubergineDeep,
          secondary: AppColors.warmStone,
          onSecondary: AppColors.aubergineDeep,
          secondaryContainer: AppColors.warmStoneLight,
          onSecondaryContainer: AppColors.lightTextPrimary,
          tertiary: AppColors.champagneGold,
          onTertiary: AppColors.aubergineDeep,
          tertiaryContainer: AppColors.champagneGoldSoft,
          onTertiaryContainer: AppColors.aubergineDeep,
          error: AppColors.errorLight,
          onError: AppColors.white,
          errorContainer: AppColors.errorLightContainer,
          onErrorContainer: AppColors.errorLight,
          surface: AppColors.white,
          onSurface: AppColors.lightTextPrimary,
          onSurfaceVariant: AppColors.lightTextSecondary,
          surfaceContainerLowest: AppColors.white,
          surfaceContainerLow: AppColors.warmStoneLight,
          surfaceContainer: AppColors.warmStoneSoft,
          surfaceContainerHigh: AppColors.aubergineTint,
          surfaceContainerHighest: AppColors.warmStone,
          outline: AppColors.warmStoneBorder,
          outlineVariant: AppColors.warmStoneSoft,
          shadow: AppColors.aubergine,
          scrim: AppColors.aubergineDeep,
          inverseSurface: AppColors.darkSurfaceElevated,
          onInverseSurface: AppColors.darkTextPrimary,
          inversePrimary: AppColors.champagneGoldLight,
        ),
        extension: MealMatrixColors.light,
        scaffoldBackground: AppColors.white,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        colorScheme: const ColorScheme(
          brightness: Brightness.dark,
          primary: AppColors.champagneGold,
          onPrimary: AppColors.aubergineDeep,
          primaryContainer: AppColors.aubergine,
          onPrimaryContainer: AppColors.warmStoneLight,
          secondary: AppColors.warmStone,
          onSecondary: AppColors.aubergineDeep,
          secondaryContainer: AppColors.darkSurfaceHighest,
          onSecondaryContainer: AppColors.darkTextPrimary,
          tertiary: AppColors.aubergineLight,
          onTertiary: AppColors.white,
          tertiaryContainer: AppColors.darkSurfaceElevated,
          onTertiaryContainer: AppColors.champagneGoldLight,
          error: AppColors.errorDark,
          onError: AppColors.darkBackground,
          errorContainer: AppColors.errorDarkContainer,
          onErrorContainer: AppColors.errorDark,
          surface: AppColors.darkBackground,
          onSurface: AppColors.darkTextPrimary,
          onSurfaceVariant: AppColors.darkTextSecondary,
          surfaceContainerLowest: AppColors.darkBackground,
          surfaceContainerLow: AppColors.darkSurface,
          surfaceContainer: AppColors.darkSurfaceElevated,
          surfaceContainerHigh: AppColors.darkSurfaceHighest,
          surfaceContainerHighest: AppColors.aubergine,
          outline: AppColors.darkBorder,
          outlineVariant: AppColors.darkSurfaceHighest,
          shadow: Colors.black,
          scrim: Colors.black,
          inverseSurface: AppColors.warmStoneLight,
          onInverseSurface: AppColors.aubergineDeep,
          inversePrimary: AppColors.aubergine,
        ),
        extension: MealMatrixColors.dark,
        scaffoldBackground: AppColors.darkBackground,
      );

  static ThemeData _build({
    required Brightness brightness,
    required ColorScheme colorScheme,
    required MealMatrixColors extension,
    required Color scaffoldBackground,
  }) {
    final bool isDark = brightness == Brightness.dark;
    final TextTheme textTheme = AppTypography.buildTextTheme(
      primaryText: extension.textPrimary,
      secondaryText: extension.textSecondary,
      mutedText: extension.textMuted,
    );

    final Color ctaBg = isDark ? AppColors.champagneGold : AppColors.aubergine;
    final Color ctaFg = isDark ? AppColors.aubergineDeep : AppColors.white;

    final OutlineInputBorder baseInputBorder = OutlineInputBorder(
      borderRadius: AppRadius.borderMd,
      borderSide: BorderSide(color: extension.cardBorder, width: 1.1),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBackground,
      textTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[extension],
      visualDensity: VisualDensity.standard,
      splashFactory: InkSparkle.splashFactory,

      // ── AppBar ─────────────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBackground,
        foregroundColor: extension.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: textTheme.headlineMedium,
        iconTheme: IconThemeData(color: extension.textPrimary, size: 22),
      ),

      // ── Cards ──────────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        color: isDark ? AppColors.darkSurfaceElevated : AppColors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderLg,
          side: BorderSide(color: extension.cardBorder, width: 1),
        ),
      ),

      // ── Buttons ────────────────────────────────────────────────────────
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ctaBg,
          foregroundColor: ctaFg,
          minimumSize: const Size(0, AppSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
          textStyle: textTheme.labelLarge,
          elevation: 0,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ctaBg,
          foregroundColor: ctaFg,
          minimumSize: const Size(0, AppSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
          textStyle: textTheme.labelLarge,
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: isDark ? AppColors.warmStone : AppColors.aubergine,
          minimumSize: const Size(0, AppSpacing.minTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          side: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.aubergine,
            width: 1.2,
          ),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: extension.goldOnSurfaceText,
          minimumSize: const Size(0, 42),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderSm),
          textStyle: textTheme.labelLarge,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.champagneGold,
        foregroundColor: AppColors.aubergineDeep,
        elevation: 2,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderLg),
      ),

      // ── Inputs ─────────────────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.darkSurface : AppColors.warmStoneLight,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: extension.textMuted),
        labelStyle: textTheme.bodyMedium,
        prefixIconColor: extension.textSecondary,
        suffixIconColor: extension.textSecondary,
        border: baseInputBorder,
        enabledBorder: baseInputBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(
            color: isDark ? AppColors.champagneGold : AppColors.aubergine,
            width: 1.6,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(color: colorScheme.error, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.borderMd,
          borderSide: BorderSide(color: colorScheme.error, width: 1.6),
        ),
      ),

      // ── Chips ──────────────────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: extension.warmStoneSurface,
        selectedColor: isDark ? AppColors.aubergine : AppColors.aubergine,
        disabledColor: extension.subtleDivider,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        labelStyle: textTheme.labelMedium!,
        secondaryLabelStyle: textTheme.labelMedium!.copyWith(
          color: AppColors.white,
        ),
        side: BorderSide(color: extension.cardBorder),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderPill),
      ),

      // ── Bottom Navigation & Rail ───────────────────────────────────────
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: isDark
            ? AppColors.aubergine
            : AppColors.aubergineTintStrong,
        height: 70,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((states) {
          final bool selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected
                ? (isDark ? AppColors.champagneGold : AppColors.aubergine)
                : extension.textMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((states) {
          final bool selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 24,
            color: selected
                ? (isDark ? AppColors.champagneGold : AppColors.aubergine)
                : extension.textMuted,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.warmStoneLight,
        indicatorColor: isDark
            ? AppColors.aubergine
            : AppColors.aubergineTintStrong,
        selectedIconTheme: IconThemeData(
          color: isDark ? AppColors.champagneGold : AppColors.aubergine,
          size: 24,
        ),
        unselectedIconTheme: IconThemeData(
          color: extension.textMuted,
          size: 22,
        ),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: isDark ? AppColors.champagneGold : AppColors.aubergine,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: extension.textMuted,
        ),
      ),

      // ── Dialogs & Sheets ───────────────────────────────────────────────
      dialogTheme: DialogThemeData(
        backgroundColor: isDark ? AppColors.darkSurfaceElevated : AppColors.white,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderXl),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: isDark ? AppColors.darkSurfaceElevated : AppColors.white,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
      ),

      // ── Feedback & Dividers ────────────────────────────────────────────
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            isDark ? AppColors.darkSurfaceHighest : AppColors.aubergineDeep,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: AppColors.white),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
      ),
      dividerTheme: DividerThemeData(
        color: extension.subtleDivider,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: isDark ? AppColors.champagneGold : AppColors.aubergine,
        linearTrackColor: extension.subtleDivider,
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xxs,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.borderMd),
        iconColor: extension.textSecondary,
        titleTextStyle: textTheme.titleMedium,
        subtitleTextStyle: textTheme.bodySmall,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return isDark ? AppColors.aubergineDeep : AppColors.white;
          }
          return extension.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return isDark ? AppColors.champagneGold : AppColors.aubergine;
          }
          return extension.warmStoneSurface;
        }),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: isDark ? AppColors.champagneGold : AppColors.aubergine,
        unselectedLabelColor: extension.textMuted,
        indicatorColor: AppColors.champagneGold,
        labelStyle: textTheme.labelLarge,
        unselectedLabelStyle: textTheme.labelMedium,
      ),
    );
  }
}
