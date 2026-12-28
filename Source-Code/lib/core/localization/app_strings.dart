import 'package:flutter/material.dart';

/// Supported UI languages for MealMatrix (English and Tamil).
enum AppLanguage { en, ta }

/// Zero-dependency localization catalog covering navigation, buttons, settings,
/// forms, validation messages, empty states, and key notices in English & Tamil.
///
/// NOTE: User-created recipe names, family member names and notes are NEVER
/// auto-translated.
class AppStrings {
  const AppStrings(this.language);

  final AppLanguage language;

  bool get isTamil => language == AppLanguage.ta;

  String _pick(String en, String ta) => isTamil ? ta : en;

  String get appName => 'MealMatrix';
  String get tagline => _pick(
        'Plan Together. Eat Better. Waste Less.',
        'சேர்ந்து திட்டமிடுவோம். நலமாக உண்போம். வீணாக்காமல் வாழ்வோம்.',
      );

  // Navigation
  String get navHome => _pick('Home', 'முகப்பு');
  String get navPlanner => _pick('Planner', 'திட்டம்');
  String get navShopping => _pick('Shopping', 'பட்டியல்');
  String get navCooking => _pick('Cooking', 'சமையல்');
  String get navFamily => _pick('Family', 'குடும்பம்');

  // Common actions
  String get save => _pick('Save', 'சேமி');
  String get cancel => _pick('Cancel', 'ரத்து');
  String get delete => _pick('Delete', 'நீக்கு');
  String get edit => _pick('Edit', 'திருத்து');
  String get retry => _pick('Retry', 'மீண்டும் முயற்சி');
  String get logout => _pick('Logout', 'வெளியேறு');
  String get confirm => _pick('Confirm', 'உறுதிப்படுத்து');
  String get search => _pick('Search', 'தேடு');

  // Settings
  String get settingsTitle => _pick('Settings', 'அமைப்புகள்');
  String get languageLabel => _pick('Language', 'மொழி');
  String get themeLabel => _pick('Appearance', 'தோற்றம்');
  String get themeSystem => _pick('System default', 'கணினி இயல்பு');
  String get themeLight => _pick('Light', 'வெளிச்சம்');
  String get themeDark => _pick('Dark', 'இருள்');
  String get notificationsLabel => _pick('Notifications', 'அறிவிப்புகள்');
  String get adminProfileLabel => _pick('Admin Profile', 'நிர்வாகி சுயவிவரம்');
  String get backupRestoreLabel => _pick('Backup & Restore', 'காப்பு & மீட்டெடுப்பு');
  String get aboutLabel => _pick('About MealMatrix', 'MealMatrix பற்றி');
  String get privacyLabel => _pick('Privacy & Local Storage', 'தனியுரிமை & உள்ளூர் சேமிப்பு');

  // Validation
  String get requiredField =>
      _pick('This field is required.', 'இந்த விவரம் கட்டாயம் தேவை.');
  String get invalidEmail =>
      _pick('Enter a valid email address.', 'சரியான மின்னஞ்சல் முகவரியை உள்ளிடவும்.');
  String get passwordMismatch =>
      _pick('Passwords do not match.', 'கடவுச்சொற்கள் பொருந்தவில்லை.');

  // Empty states
  String get emptyRecipes =>
      _pick('No recipes added yet.', 'இன்னும் சமையல் குறிப்புகள் சேர்க்கப்படவில்லை.');
  String get emptyShopping =>
      _pick('Your shopping list is empty.', 'உங்கள் வாங்கும் பட்டியல் காலியாக உள்ளது.');
  String get emptyHistory =>
      _pick('No completed meals recorded yet.', 'நிறைவடைந்த உணவுகள் எதுவும் பதிவாகவில்லை.');
}

/// Live language switcher updating the widget tree without restarting the app.
class LocaleController extends ChangeNotifier {
  LocaleController({AppLanguage initialLanguage = AppLanguage.en})
      : _language = initialLanguage;

  AppLanguage _language;

  AppLanguage get language => _language;
  Locale get locale => Locale(_language.name);
  AppStrings get strings => AppStrings(_language);

  void setLanguage(AppLanguage next) {
    if (_language == next) return;
    _language = next;
    notifyListeners();
  }
}

class LocaleScope extends InheritedNotifier<LocaleController> {
  const LocaleScope({
    super.key,
    required LocaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static LocaleController of(BuildContext context) {
    final LocaleScope? scope =
        context.dependOnInheritedWidgetOfExactType<LocaleScope>();
    assert(scope != null && scope.notifier != null, 'No LocaleScope found.');
    return scope!.notifier!;
  }

  static AppStrings strings(BuildContext context) => of(context).strings;
}
