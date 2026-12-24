import '../../../core/storage/key_value_store.dart';

/// Persists whether the user has completed the MealMatrix onboarding flow.
class OnboardingPreferences {
  OnboardingPreferences(this._store);

  static const String _completedKey = 'mealmatrix_onboarding_completed_v1';

  final KeyValueStore _store;

  Future<bool> isCompleted() async {
    return (await _store.readBool(_completedKey)) ?? false;
  }

  Future<void> markCompleted() async {
    await _store.writeBool(_completedKey, true);
  }

  /// Intended strictly for explicit app-reset flows initiated by the user.
  Future<void> reset() async {
    await _store.remove(_completedKey);
  }
}
