import 'dart:math';
import '../../../core/database/database_driver.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/database/repositories/entity_repositories.dart';

/// Standard food-preference, dietary-goal and dislike presets.
///
/// NOTE: Dietary options are meal-planning preferences only, NOT medical advice.
abstract final class PreferenceOptions {
  static const List<String> foodTypes = <String>[
    'Vegetarian',
    'Non-Vegetarian',
    'Eggetarian',
    'Vegan',
    'Jain',
    'No Specific Preference',
  ];

  static const List<String> dietaryGoals = <String>[
    'Balanced diet',
    'High protein',
    'Low carbohydrate',
    'Low fat',
    'Low sugar',
  ];

  static const List<String> commonDislikes = <String>[
    'Bitter gourd',
    'Brinjal',
    'Coriander',
    'Onion',
    'Garlic',
    'Mushroom',
    'Capsicum',
    'Excess chili',
  ];
}

/// Manages food preferences, dietary goals, dislikes & allergies per member.
class PreferencesService {
  PreferencesService(
    this._db, {
    DateTime Function()? clock,
    Random? random,
  })  : _clock = clock ?? DateTime.now,
        _random = random ?? Random.secure();

  final MealMatrixDatabaseService _db;
  final DateTime Function() _clock;
  final Random _random;

  String _nowIso() => _clock().toUtc().toIso8601String();

  String _newId(String prefix) {
    final List<int> bytes = List<int>.generate(6, (_) => _random.nextInt(256));
    return '$prefix-${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
  }

  Future<FamilyMember> updateDietType(
    FamilyMember member,
    String dietType,
  ) async {
    final String clean = sanitizeText(dietType);
    if (clean.isEmpty) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Diet preference cannot be empty.',
      );
    }
    return _db.members.update(
      FamilyMember(
        id: member.id,
        familyId: member.familyId,
        name: member.name,
        relationship: member.relationship,
        ageGroup: member.ageGroup,
        dietType: clean,
        portionFactor: member.portionFactor,
        dailyCalorieTarget: member.dailyCalorieTarget,
        spiceLevel: member.spiceLevel,
        notes: member.notes,
        isActive: member.isActive,
        createdAtIso: member.createdAtIso,
        updatedAtIso: _nowIso(),
      ),
    );
  }

  Future<List<FoodPreference>> getPreferences(String memberId) =>
      _db.preferences.findByField('member_id', memberId);

  Future<FoodPreference> addPreference({
    required String memberId,
    required String preferenceType, // like | dislike | cuisine
    required String value,
    int weight = 3,
  }) async {
    final FamilyMember? member = await _db.members.getById(memberId);
    if (member == null) {
      throw const MealMatrixDbException(
        DbErrorCode.foreignKeyViolation,
        'Selected family member does not exist.',
      );
    }
    final String now = _nowIso();
    return _db.preferences.create(
      FoodPreference(
        id: _newId('prf'),
        memberId: memberId,
        preferenceType: preferenceType,
        value: sanitizeText(value),
        weight: weight,
        createdAtIso: now,
        updatedAtIso: now,
      ),
    );
  }

  Future<bool> deletePreference(String id) => _db.preferences.delete(id);

  Future<List<Allergy>> getAllergies(String memberId) =>
      _db.allergies.findByField('member_id', memberId);

  Future<List<Allergy>> getAllergiesForFamily(String familyId) async {
    final List<FamilyMember> members =
        await _db.members.findByField('family_id', familyId);
    final List<Allergy> all = <Allergy>[];
    for (final FamilyMember m in members.where((m) => m.isActive)) {
      all.addAll(await _db.allergies.findByField('member_id', m.id));
    }
    return all;
  }

  Future<Allergy> addAllergy({
    required String memberId,
    required String allergenName,
    required String severity,
    String? notes,
  }) async {
    final FamilyMember? member = await _db.members.getById(memberId);
    if (member == null) {
      throw const MealMatrixDbException(
        DbErrorCode.foreignKeyViolation,
        'Selected family member does not exist.',
      );
    }
    final String now = _nowIso();
    return _db.allergies.create(
      Allergy(
        id: _newId('alg'),
        memberId: memberId,
        allergenName: sanitizeText(allergenName),
        severity: severity,
        notes: (notes ?? '').trim().isEmpty ? null : sanitizeText(notes!),
        createdAtIso: now,
        updatedAtIso: now,
      ),
    );
  }

  Future<Allergy> updateAllergy(
    Allergy existing, {
    required String allergenName,
    required String severity,
    String? notes,
  }) async {
    return _db.allergies.update(
      Allergy(
        id: existing.id,
        memberId: existing.memberId,
        allergenName: sanitizeText(allergenName),
        severity: severity,
        notes: (notes ?? '').trim().isEmpty ? null : sanitizeText(notes!),
        createdAtIso: existing.createdAtIso,
        updatedAtIso: _nowIso(),
      ),
    );
  }

  Future<bool> deleteAllergy(String id) => _db.allergies.delete(id);
}
