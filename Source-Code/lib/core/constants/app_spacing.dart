import 'package:flutter/material.dart';
import 'app_colors.dart';

/// 4dp spacing scale and responsive layout breakpoints for MealMatrix.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Minimum interactive tap target per accessibility guidelines.
  static const double minTouchTarget = 48;

  /// Responsive viewport breakpoints (logical pixels).
  static const double compactMax = 600;
  static const double mediumMax = 960;
  static const double maxContentWidth = 1200;

  static const EdgeInsets pagePaddingCompact = EdgeInsets.symmetric(
    horizontal: md,
    vertical: md,
  );
  static const EdgeInsets pagePaddingExpanded = EdgeInsets.symmetric(
    horizontal: xxl,
    vertical: xl,
  );

  static const EdgeInsets cardPadding = EdgeInsets.all(md);
  static const EdgeInsets cardPaddingLg = EdgeInsets.all(lg);
}

/// Consistent corner-radius tokens used across cards, inputs, sheets & chips.
abstract final class AppRadius {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double pill = 999;

  static const BorderRadius borderXs = BorderRadius.all(Radius.circular(xs));
  static const BorderRadius borderSm = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius borderMd = BorderRadius.all(Radius.circular(md));
  static const BorderRadius borderLg = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius borderXl = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius borderPill = BorderRadius.all(Radius.circular(pill));

  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}

/// Standardized transition durations and easing curves.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 260);
  static const Duration slow = Duration(milliseconds: 420);
  static const Curve standardCurve = Curves.easeOutCubic;
  static const Curve emphasizeCurve = Curves.easeInOutCubic;
}

/// Subtle Aubergine-tinted elevation shadows (never harsh pure-black drops).
abstract final class AppShadows {
  static List<BoxShadow> cardLight = [
    BoxShadow(
      color: AppColors.aubergine.withValues(alpha: 0.06),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
    BoxShadow(
      color: AppColors.aubergine.withValues(alpha: 0.03),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> cardDark = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.32),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> subtleGoldGlow = [
    BoxShadow(
      color: AppColors.champagneGold.withValues(alpha: 0.22),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];
}
