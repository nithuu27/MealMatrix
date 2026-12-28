import 'dart:convert';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/database/repositories/entity_repositories.dart';

enum ReminderCategory {
  meals,
  shopping,
  cookingTimer,
  leftovers,
  budget,
  festivals,
}

class AppReminder {
  const AppReminder({
    required this.dedupeKey,
    required this.category,
    required this.title,
    required this.body,
    required this.createdAtIso,
  });

  final String dedupeKey;
  final ReminderCategory category;
  final String title;
  final String body;
  final String createdAtIso;
}

/// Transparent local reminder center with per-category preferences and
/// duplicate prevention.
///
/// NOTE: OS-level background scheduling/push alerts require wiring
/// `flutter_local_notifications` and runtime Android/iOS permissions once
/// platform packages are installed.
class NotificationCenterService {
  NotificationCenterService(this._db);

  static const String _prefsKey = 'mealmatrix_notification_prefs_v1';

  final MealMatrixDatabaseService _db;
  final Map<String, AppReminder> _items = <String, AppReminder>{};

  Future<Map<ReminderCategory, bool>> loadPreferences() async {
    final AppSetting? raw = await _db.settings.getById(_prefsKey);
    final Map<ReminderCategory, bool> defaults = <ReminderCategory, bool>{
      for (final ReminderCategory c in ReminderCategory.values) c: true,
    };
    if (raw == null || raw.value.isEmpty) return defaults;
    final Object? decoded = jsonDecode(raw.value);
    if (decoded is! Map<String, dynamic>) return defaults;
    for (final ReminderCategory c in ReminderCategory.values) {
      final Object? v = decoded[c.name];
      if (v is bool) defaults[c] = v;
    }
    return defaults;
  }

  Future<void> setCategoryEnabled(ReminderCategory category, bool enabled) async {
    final Map<ReminderCategory, bool> current = await loadPreferences();
    current[category] = enabled;
    final String now = DateTime.now().toUtc().toIso8601String();
    final String encoded = jsonEncode(
      <String, bool>{
        for (final MapEntry<ReminderCategory, bool> e in current.entries)
          e.key.name: e.value,
      },
    );
    final AppSetting? existing = await _db.settings.getById(_prefsKey);
    if (existing == null) {
      await _db.settings.create(
        AppSetting(id: _prefsKey, value: encoded, createdAtIso: now, updatedAtIso: now),
      );
    } else {
      await _db.settings.update(
        AppSetting(
          id: _prefsKey,
          value: encoded,
          createdAtIso: existing.createdAtIso,
          updatedAtIso: now,
        ),
      );
    }
  }

  /// Adds an in-app reminder only if its category is enabled and `dedupeKey`
  /// has not already been posted.
  Future<bool> publish(AppReminder reminder) async {
    final Map<ReminderCategory, bool> prefs = await loadPreferences();
    if (!(prefs[reminder.category] ?? true)) return false;
    if (_items.containsKey(reminder.dedupeKey)) return false;
    _items[reminder.dedupeKey] = reminder;
    return true;
  }

  List<AppReminder> listActive() => _items.values.toList(growable: false);

  void dismiss(String dedupeKey) => _items.remove(dedupeKey);
}
