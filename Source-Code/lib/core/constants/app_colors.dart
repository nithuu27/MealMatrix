import 'package:flutter/material.dart';

/// Official MealMatrix colour palette and derived tonal surface tokens.
///
/// Distribution guideline:
/// - 60% Aubergine (`#39283F`)
/// - 30% Warm Stone (`#D8D0C4`)
/// - 10% Champagne Gold (`#C9A66B`)
///
/// All neutral/surface tokens are derived strictly from these brand colours,
/// White (`#FFFFFF`), and Dark Background (`#17131A`) to preserve a cohesive
/// commercial visual identity.
abstract final class AppColors {
  // ── Official Brand Anchors ───────────────────────────────────────────────
  static const Color aubergine = Color(0xFF39283F);
  static const Color warmStone = Color(0xFFD8D0C4);
  static const Color champagneGold = Color(0xFFC9A66B);
  static const Color white = Color(0xFFFFFFFF);
  static const Color darkBackground = Color(0xFF17131A);

  // ── Aubergine Tonal Ramp ─────────────────────────────────────────────────
  static const Color aubergineDeep = Color(0xFF281B2C);
  static const Color aubergineMedium = Color(0xFF4D3854);
  static const Color aubergineLight = Color(0xFF6B5373);
  static const Color aubergineTint = Color(0xFFF3EEF5);
  static const Color aubergineTintStrong = Color(0xFFE6DCE9);

  // ── Warm Stone Tonal Ramp ────────────────────────────────────────────────
  static const Color warmStoneLight = Color(0xFFF7F4F0);
  static const Color warmStoneSoft = Color(0xFFEDE8E0);
  static const Color warmStoneBorder = Color(0xFFCEC4B6);
  static const Color warmStoneMuted = Color(0xFF9C9184);
  static const Color warmStoneText = Color(0xFF5D5348);

  // ── Champagne Gold Tonal Ramp ────────────────────────────────────────────
  static const Color champagneGoldSoft = Color(0xFFF5EFE3);
  static const Color champagneGoldLight = Color(0xFFDFC597);
  /// Darker accessible gold for text/icons rendered on light surfaces (WCAG AA).
  static const Color champagneGoldText = Color(0xFF83642E);
  static const Color champagneGoldDark = Color(0xFF9F7E46);

  // ── Dark Mode Surfaces (Derived from #17131A + #39283F) ──────────────────
  static const Color darkSurface = Color(0xFF1E1922);
  static const Color darkSurfaceElevated = Color(0xFF261F2C);
  static const Color darkSurfaceHighest = Color(0xFF312838);
  static const Color darkBorder = Color(0xFF3E3247);
  static const Color darkTextPrimary = Color(0xFFF5F1EB);
  static const Color darkTextSecondary = Color(0xFFC7BEB2);
  static const Color darkTextMuted = Color(0xFF978D82);

  // ── Light Mode Text (Derived from #39283F) ───────────────────────────────
  static const Color lightTextPrimary = Color(0xFF241A28);
  static const Color lightTextSecondary = Color(0xFF5A4E5F);
  static const Color lightTextMuted = Color(0xFF7B7080);

  // ── Restrained Status Tones (Harmonized for Accessibility) ───────────────
  static const Color errorLight = Color(0xFF8E2B3B);
  static const Color errorLightContainer = Color(0xFFF8E8EB);
  static const Color errorDark = Color(0xFFE58A97);
  static const Color errorDarkContainer = Color(0xFF452028);

  static const Color successLight = Color(0xFF35594A);
  static const Color successLightContainer = Color(0xFFE7F0EC);
  static const Color successDark = Color(0xFF8FC4AD);
  static const Color successDarkContainer = Color(0xFF1D332B);

  static const Color warningLight = champagneGoldText;
  static const Color warningLightContainer = champagneGoldSoft;
  static const Color warningDark = champagneGoldLight;
  static const Color warningDarkContainer = Color(0xFF3B301E);
}
