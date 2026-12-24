import 'package:flutter/material.dart';

/// Holds and updates the active [ThemeMode] for MealMatrix.
///
/// Designed to persist later via `app_settings` without coupling the UI layer
/// to a specific database or state-management package.
class ThemeController extends ChangeNotifier {
  ThemeController({ThemeMode initialMode = ThemeMode.system})
      : _themeMode = initialMode;

  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  bool get isDarkSelected => _themeMode == ThemeMode.dark;

  void setThemeMode(ThemeMode mode) {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
  }

  /// Toggles directly between light and dark modes.
  void toggleLightDark({required Brightness platformBrightness}) {
    final bool currentlyDark = _themeMode == ThemeMode.dark ||
        (_themeMode == ThemeMode.system &&
            platformBrightness == Brightness.dark);
    setThemeMode(currentlyDark ? ThemeMode.light : ThemeMode.dark);
  }
}

/// Exposes [ThemeController] down the widget tree using Flutter primitives.
class ThemeScope extends InheritedNotifier<ThemeController> {
  const ThemeScope({
    super.key,
    required ThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static ThemeController of(BuildContext context) {
    final ThemeScope? scope =
        context.dependOnInheritedWidgetOfExactType<ThemeScope>();
    assert(
      scope != null && scope.notifier != null,
      'No ThemeScope found in widget tree. Wrap MaterialApp with ThemeScope.',
    );
    return scope!.notifier!;
  }
}
