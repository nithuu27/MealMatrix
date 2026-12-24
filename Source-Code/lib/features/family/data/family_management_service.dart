import 'dart:math';
import '../../../core/database/database_driver.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/database/repositories/entity_repositories.dart';
import '../domain/family_code_generator.dart';

/// Hydrated family member view model bundling preferences and allergies.
class FamilyMemberDetails {
  const FamilyMemberDetails({
    required this.member,
    required this.preferences,
    required this.allergies,
  });

  final FamilyMember member;
  final List<FoodPreference> preferences;
  final List<Allergy> allergies;

  List<String> get likes => preferences
      .where((p) => p.preferenceType == 'like')
      .map((p) => p.value)
      .toList(growable: false);

  List<String> get dislikes => preferences
      .where((p) => p.preferenceType == 'dislike')
      .map((p) => p.value)
      .toList(growable: false);
}

/// Manages real CRUD operations across Family, FamilyMember, FoodPreference
/// and Allergy tables while enforcing duplicate checks and safe relationships.
class FamilyManagementService {
  FamilyManagementService(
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
    final String hex =
        bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '$prefix-$hex';
  }

  Future<Family?> getPrimaryFamily(String adminId) async {
    final List<Family> families =
        await _db.families.findByField('admin_id', adminId);
    return families.isEmpty ? null : families.first;
  }

  Future<Family> createFamily({
    required String adminId,
    required String name,
    String? description,
    int expectedMembers = 4,
    String? region,
    String currencyCode = 'INR',
  }) async {
    final String cleanName = sanitizeText(name);
    if (cleanName.isEmpty) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Family name is required.',
      );
    }

    final List<Family> existing =
        await _db.families.findByField('admin_id', adminId);
    if (existing.any(
      (f) => f.name.toLowerCase() == cleanName.toLowerCase(),
    )) {
      throw const MealMatrixDbException(
        DbErrorCode.duplicateKey,
        'A family with this name already exists for this administrator.',
      );
    }

    final String now = _nowIso();
    final Family family = Family(
      id: _newId('fam'),
      adminId: adminId,
      name: cleanName,
      description:
          (description ?? '').trim().isEmpty ? null : sanitizeText(description!),
      expectedMembers: expectedMembers,
      region: (region ?? '').trim().isEmpty ? null : sanitizeText(region!),
      familyCode: FamilyCodeGenerator.generate(random: _random),
      currencyCode: currencyCode,
      defaultServings: expectedMembers < 1 ? 1 : expectedMembers,
      createdAtIso: now,
      updatedAtIso: now,
    );
    return _db.families.create(family);
  }

  Future<Family> updateFamily(
    Family existing, {
    required String name,
    String? description,
    required int expectedMembers,
    String? region,
  }) async {
    final Family updated = Family(
      id: existing.id,
      adminId: existing.adminId,
      name: sanitizeText(name),
      description:
          (description ?? '').trim().isEmpty ? null : sanitizeText(description!),
      expectedMembers: expectedMembers,
      region: (region ?? '').trim().isEmpty ? null : sanitizeText(region!),
      familyCode: existing.familyCode ??
          FamilyCodeGenerator.generate(random: _random),
      currencyCode: existing.currencyCode,
      defaultServings: expectedMembers < 1 ? 1 : expectedMembers,
      createdAtIso: existing.createdAtIso,
      updatedAtIso: _nowIso(),
    );
    return _db.families.update(updated);
  }

  Future<List<FamilyMemberDetails>> listMemberDetails(String familyId) async {
    final List<FamilyMember> members =
        await _db.members.findByField('family_id', familyId);
    final List<FamilyMemberDetails> result = <FamilyMemberDetails>[];
    for (final FamilyMember member in members) {
      final List<FoodPreference> prefs =
          await _db.preferences.findByField('member_id', member.id);
      final List<Allergy> allergies =
          await _db.allergies.findByField('member_id', member.id);
      result.add(
        FamilyMemberDetails(
          member: member,
          preferences: prefs,
          allergies: allergies,
        ),
      );
    }
    return result;
  }

  Future<FamilyMemberDetails> saveMember({
    String? existingMemberId,
    required String familyId,
    required String name,
    required String relationship,
    required String ageGroup,
    required String dietType,
    double portionFactor = 1.0,
    int dailyCalorieTarget = 2000,
    String spiceLevel = 'medium',
    String? notes,
    List<String> likedFoods = const <String>[],
    List<String> dislikedIngredients = const <String>[],
    List<({String name, String severity})> allergies = const [],
  }) async {
    final String cleanName = sanitizeText(name);
    if (cleanName.isEmpty) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Member name is required.',
      );
    }

    // Prevent accidental duplicate member name + relationship inside same family.
    final List<FamilyMember> siblings =
        await _db.members.findByField('family_id', familyId);
    final bool duplicate = siblings.any(
      (m) =>
          m.id != existingMemberId &&
          m.name.toLowerCase() == cleanName.toLowerCase() &&
          m.relationship.toLowerCase() == relationship.trim().toLowerCase(),
    );
    if (duplicate) {
      throw const MealMatrixDbException(
        DbErrorCode.duplicateKey,
        'This family member is already listed.',
      );
    }

    final String now = _nowIso();
    return _db.driver.runTransaction<FamilyMemberDetails>((_) async {
      final FamilyMember saved;
      if (existingMemberId == null) {
        saved = await _db.members.create(
          FamilyMember(
            id: _newId('mem'),
            familyId: familyId,
            name: cleanName,
            relationship: sanitizeText(relationship),
            ageGroup: sanitizeText(ageGroup),
            dietType: sanitizeText(dietType),
            portionFactor: portionFactor,
            dailyCalorieTarget: dailyCalorieTarget,
            spiceLevel: sanitizeText(spiceLevel),
            notes: (notes ?? '').trim().isEmpty ? null : sanitizeText(notes!),
            createdAtIso: now,
            updatedAtIso: now,
          ),
        );
      } else {
        final FamilyMember? current = await _db.members.getById(existingMemberId);
        if (current == null) {
          throw const MealMatrixDbException(
            DbErrorCode.notFound,
            'Family member not found.',
          );
        }
        saved = await _db.members.update(
          FamilyMember(
            id: current.id,
            familyId: current.familyId,
            name: cleanName,
            relationship: sanitizeText(relationship),
            ageGroup: sanitizeText(ageGroup),
            dietType: sanitizeText(dietType),
            portionFactor: portionFactor,
            dailyCalorieTarget: dailyCalorieTarget,
            spiceLevel: sanitizeText(spiceLevel),
            notes: (notes ?? '').trim().isEmpty ? null : sanitizeText(notes!),
            isActive: current.isActive,
            createdAtIso: current.createdAtIso,
            updatedAtIso: now,
          ),
        );

        // Replace member-scoped preferences & allergies cleanly without touching
        // any other member or recipe records.
        for (final FoodPreference oldPref
            in await _db.preferences.findByField('member_id', saved.id)) {
          await _db.preferences.delete(oldPref.id);
        }
        for (final Allergy oldAlg
            in await _db.allergies.findByField('member_id', saved.id)) {
          await _db.allergies.delete(oldAlg.id);
        }
      }

      final Set<String> seenPrefs = <String>{};
      final List<FoodPreference> savedPrefs = <FoodPreference>[];
      for (final String like in likedFoods) {
        final String clean = sanitizeText(like);
        if (clean.isEmpty || !seenPrefs.add('like:${clean.toLowerCase()}')) {
          continue;
        }
        savedPrefs.add(
          await _db.preferences.create(
            FoodPreference(
              id: _newId('prf'),
              memberId: saved.id,
              preferenceType: 'like',
              value: clean,
              createdAtIso: now,
              updatedAtIso: now,
            ),
          ),
        );
      }
      for (final String dislike in dislikedIngredients) {
        final String clean = sanitizeText(dislike);
        if (clean.isEmpty || !seenPrefs.add('dislike:${clean.toLowerCase()}')) {
          continue;
        }
        savedPrefs.add(
          await _db.preferences.create(
            FoodPreference(
              id: _newId('prf'),
              memberId: saved.id,
              preferenceType: 'dislike',
              value: clean,
              createdAtIso: now,
              updatedAtIso: now,
            ),
          ),
        );
      }

      final Set<String> seenAllergens = <String>{};
      final List<Allergy> savedAllergies = <Allergy>[];
      for (final ({String name, String severity}) entry in allergies) {
        final String clean = sanitizeText(entry.name);
        if (clean.isEmpty || !seenAllergens.add(clean.toLowerCase())) continue;
        savedAllergies.add(
          await _db.allergies.create(
            Allergy(
              id: _newId('alg'),
              memberId: saved.id,
              allergenName: clean,
              severity: entry.severity,
              createdAtIso: now,
              updatedAtIso: now,
            ),
          ),
        );
      }

      return FamilyMemberDetails(
        member: saved,
        preferences: savedPrefs,
        allergies: savedAllergies,
      );
    });
  }

  /// Safely deletes a single member and their cascaded preferences/allergies
  /// without affecting unrelated families or recipes.
  Future<bool> deleteMember(String memberId) => _db.members.delete(memberId);
}
