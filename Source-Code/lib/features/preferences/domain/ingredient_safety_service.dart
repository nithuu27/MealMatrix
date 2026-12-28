import '../../../core/database/meal_matrix_entities.dart';

/// Safety classification returned by [IngredientSafetyService].
enum RecipeSafetyStatus {
  /// No known allergens matched and ingredient data is present.
  noKnownMatch,

  /// Ingredient list or allergen metadata is incomplete — treat cautiously.
  incompleteData,

  /// One or more family member allergens matched this recipe — BLOCK selection.
  unsafe,
}

/// Detailed match explaining why a recipe was flagged for a family member.
class AllergenMatch {
  const AllergenMatch({
    required this.allergenName,
    required this.memberName,
    required this.severity,
    required this.source,
  });

  final String allergenName;
  final String memberName;
  final String severity;
  final String source; // e.g., 'recipe allergen tag' or 'ingredient: Peanut'
}

/// Result of checking a single recipe against all relevant family allergies.
///
/// IMPORTANT: Matching known allergens helps reduce risk but does NOT guarantee
/// a meal is medically safe. Cross-contamination and package-label verification
/// remain necessary.
class SafetyCheckResult {
  const SafetyCheckResult({
    required this.status,
    required this.matches,
    required this.reason,
  });

  static const String medicalDisclaimer =
      'Allergy matching cannot guarantee medical safety. Always verify '
      'packaged ingredient labels and watch for cross-contamination.';

  final RecipeSafetyStatus status;
  final List<AllergenMatch> matches;
  final String reason;

  bool get isBlocked => status == RecipeSafetyStatus.unsafe;
  bool get hasWarning => status != RecipeSafetyStatus.noKnownMatch;

  List<String> get matchedAllergenNames =>
      matches.map((m) => m.allergenName).toSet().toList(growable: false);
}

/// Common household allergen aliases used for cautious ingredient matching.
abstract final class CommonAllergens {
  static const List<String> standard = <String>[
    'Peanuts',
    'Tree nuts',
    'Milk',
    'Dairy',
    'Eggs',
    'Wheat',
    'Gluten',
    'Soy',
    'Fish',
    'Shellfish',
    'Sesame',
  ];

  static const Map<String, List<String>> _aliases = <String, List<String>>{
    'peanuts': <String>['peanut', 'groundnut', 'moongphali', 'kadalai'],
    'peanut': <String>['peanut', 'groundnut', 'moongphali', 'kadalai'],
    'tree nuts': <String>[
      'almond', 'cashew', 'walnut', 'pistachio', 'hazelnut', 'pecan',
      'badam', 'kaju', 'pista', 'nut',
    ],
    'milk': <String>['milk', 'cream', 'butter', 'ghee', 'curd', 'yogurt', 'paneer', 'cheese', 'whey'],
    'dairy': <String>['milk', 'cream', 'butter', 'ghee', 'curd', 'yogurt', 'paneer', 'cheese', 'dairy', 'whey', 'lactose'],
    'eggs': <String>['egg', 'mayonnaise', 'albumin'],
    'egg': <String>['egg', 'mayonnaise', 'albumin'],
    'wheat': <String>['wheat', 'atta', 'maida', 'semolina', 'rava', 'sooji', 'chapati', 'naan', 'roti'],
    'gluten': <String>['gluten', 'wheat', 'barley', 'rye', 'maida', 'atta', 'semolina', 'rava', 'sooji'],
    'soy': <String>['soy', 'soya', 'tofu', 'edamame', 'miso', 'soy sauce'],
    'fish': <String>['fish', 'salmon', 'tuna', 'sardine', 'mackerel', 'anchovy'],
    'shellfish': <String>['shellfish', 'prawn', 'shrimp', 'crab', 'lobster', 'mussel', 'clam'],
    'sesame': <String>['sesame', 'til', 'gingelly', 'tahini'],
  };

  static List<String> keywordsFor(String allergenName) {
    final String lower = allergenName.trim().toLowerCase();
    final List<String> base = <String>[lower];
    final List<String>? extras = _aliases[lower];
    if (extras != null) base.addAll(extras);
    return base.toSet().toList(growable: false);
  }
}

/// Critical safety service checking recipes against every relevant family
/// member's recorded allergies. Always takes priority over taste, budget,
/// nutrition, and variety.
class IngredientSafetyService {
  const IngredientSafetyService();

  SafetyCheckResult checkRecipe({
    required Recipe recipe,
    required List<Ingredient> recipeIngredients,
    required List<Allergy> familyAllergies,
    required Map<String, String> memberNamesById,
    bool treatIncompleteIngredientsAsCaution = true,
  }) {
    if (familyAllergies.isEmpty) {
      return const SafetyCheckResult(
        status: RecipeSafetyStatus.noKnownMatch,
        matches: <AllergenMatch>[],
        reason: 'No family allergies recorded.',
      );
    }

    final List<AllergenMatch> matches = <AllergenMatch>[];
    final String titleText =
        '${recipe.titleEn} ${recipe.titleTa ?? ''}'.toLowerCase();
    final List<String> tagTokens = recipe.allergenTags
        .split(',')
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toList(growable: false);

    for (final Allergy allergy in familyAllergies) {
      final List<String> keywords =
          CommonAllergens.keywordsFor(allergy.allergenName);
      final String memberName =
          memberNamesById[allergy.memberId] ?? 'Family member';

      // 1. Check explicit recipe allergen tags.
      bool matchedTag = false;
      for (final String tag in tagTokens) {
        if (keywords.any((k) => tag.contains(k) || k.contains(tag))) {
          matches.add(AllergenMatch(
            allergenName: allergy.allergenName,
            memberName: memberName,
            severity: allergy.severity,
            source: 'recipe allergen tag ($tag)',
          ));
          matchedTag = true;
          break;
        }
      }
      if (matchedTag) continue;

      // 2. Check linked ingredients (name + allergenTag).
      bool matchedIngredient = false;
      for (final Ingredient ing in recipeIngredients) {
        final String ingText =
            '${ing.nameEn} ${ing.nameTa ?? ''} ${ing.allergenTag ?? ''}'
                .toLowerCase();
        if (keywords.any((k) => _containsWordOrPhrase(ingText, k))) {
          matches.add(AllergenMatch(
            allergenName: allergy.allergenName,
            memberName: memberName,
            severity: allergy.severity,
            source: 'ingredient (${ing.nameEn})',
          ));
          matchedIngredient = true;
          break;
        }
      }
      if (matchedIngredient) continue;

      // 3. Conservative check against recipe title when ingredients are sparse.
      if (keywords.any((k) => _containsWordOrPhrase(titleText, k))) {
        matches.add(AllergenMatch(
          allergenName: allergy.allergenName,
          memberName: memberName,
          severity: allergy.severity,
          source: 'recipe name (${recipe.titleEn})',
        ));
      }
    }

    if (matches.isNotEmpty) {
      final String names =
          matches.map((m) => m.allergenName).toSet().join(', ');
      return SafetyCheckResult(
        status: RecipeSafetyStatus.unsafe,
        matches: matches,
        reason: 'Blocked: contains or may contain $names.',
      );
    }

    if (treatIncompleteIngredientsAsCaution &&
        recipeIngredients.isEmpty &&
        recipe.allergenTags.trim().isEmpty) {
      return const SafetyCheckResult(
        status: RecipeSafetyStatus.incompleteData,
        matches: <AllergenMatch>[],
        reason:
            'Ingredient list and allergen tags are incomplete. Verify manually '
            'before serving.',
      );
    }

    return const SafetyCheckResult(
      status: RecipeSafetyStatus.noKnownMatch,
      matches: <AllergenMatch>[],
      reason: 'No known family allergens matched.',
    );
  }

  bool _containsWordOrPhrase(String haystack, String needle) {
    if (needle.isEmpty) return false;
    final String escaped = RegExp.escape(needle);
    return RegExp('\\b$escaped\\b').hasMatch(haystack) ||
        (needle.length >= 4 && haystack.contains(needle));
  }
}
