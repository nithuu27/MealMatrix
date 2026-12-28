import '../../../core/database/meal_matrix_entities.dart';
import '../../preferences/domain/ingredient_safety_service.dart';

/// User-selected options for the transparent, rule-based meal generator.
///
/// NOTE: This is a deterministic rule-based engine — NOT artificial intelligence.
class MealGenerationOptions {
  const MealGenerationOptions({
    this.selectedDays = const <int>[0, 1, 2, 3, 4, 5, 6],
    this.selectedSlots = const <String>['breakfast', 'lunch', 'dinner'],
    this.servings = 4,
    this.preferredDiet,
    this.weeklyBudgetMinor,
    this.maxPrepMinutes,
    this.prioritizeVariety = true,
    this.dayTypesByIndex = const <int, String>{},
  });

  final List<int> selectedDays;
  final List<String> selectedSlots;
  final int servings;
  final String? preferredDiet;
  final int? weeklyBudgetMinor;
  final int? maxPrepMinutes;
  final bool prioritizeVariety;
  final Map<int, String> dayTypesByIndex;
}

/// One generated meal proposal with its allergy status and selection rationale.
class GeneratedMealProposal {
  const GeneratedMealProposal({
    required this.dayIndex,
    required this.mealSlot,
    required this.dayType,
    required this.recipe,
    required this.servings,
    required this.estimatedCostMinor,
    required this.safety,
    required this.rationale,
  });

  final int dayIndex;
  final String mealSlot;
  final String dayType;
  final Recipe recipe;
  final int servings;
  final int estimatedCostMinor;
  final SafetyCheckResult safety;
  final String rationale;
}

/// Full preview returned before saving to the database.
class MealGenerationResult {
  const MealGenerationResult({
    required this.proposals,
    required this.warnings,
    required this.excludedForAllergyCount,
    required this.estimatedTotalCostMinor,
    required this.hasReliableCostData,
    required this.hasNutritionData,
  });

  final List<GeneratedMealProposal> proposals;
  final List<String> warnings;
  final int excludedForAllergyCount;
  final int estimatedTotalCostMinor;
  final bool hasReliableCostData;
  final bool hasNutritionData;
}

/// Transparent, deterministic rule-based weekly meal generator.
///
/// Strict priority order:
/// 1. Allergy safety (HARD EXCLUSION — never overridden).
/// 2. Dietary restrictions (strictest compatible household rule).
/// 3. Meal category compatibility (`breakfast` / `lunch` / `dinner`).
/// 4. Festival & fasting day rules when configured.
/// 5. Family preferences & disliked ingredients (never overrides safety).
/// 6. Repetition prevention using same-week choices & [MealHistory].
/// 7. Nutrition balance (only when real nutrition data is present).
/// 8. Budget & preparation time.
/// 9. Variety score.
class RuleBasedMealGenerator {
  const RuleBasedMealGenerator({
    this.safetyService = const IngredientSafetyService(),
  });

  final IngredientSafetyService safetyService;

  static int _dietStrictness(String diet) {
    switch (diet.toLowerCase()) {
      case 'jain':
        return 4;
      case 'vegan':
        return 3;
      case 'vegetarian':
        return 2;
      case 'eggetarian':
        return 1;
      default:
        return 0;
    }
  }

  static bool _isDietCompatible(String recipeDiet, String requiredDiet) {
    final String r = recipeDiet.toLowerCase();
    final String req = requiredDiet.toLowerCase();
    if (req.isEmpty || req == 'no specific preference' || req == 'non-vegetarian') {
      return true;
    }
    if (req == 'jain') return r == 'jain';
    if (req == 'vegan') return r == 'vegan' || r == 'jain';
    if (req == 'vegetarian') {
      return r == 'vegetarian' || r == 'vegan' || r == 'jain';
    }
    if (req == 'eggetarian') {
      return r == 'eggetarian' ||
          r == 'vegetarian' ||
          r == 'vegan' ||
          r == 'jain';
    }
    return r == req;
  }

  MealGenerationResult generate({
    required MealGenerationOptions options,
    required List<Recipe> recipes,
    required Map<String, List<Ingredient>> ingredientsByRecipeId,
    required List<FamilyMember> members,
    required List<Allergy> familyAllergies,
    required List<FoodPreference> familyPreferences,
    required List<MealHistory> recentHistory,
    List<GeneratedMealProposal> existingProposals =
        const <GeneratedMealProposal>[],
  }) {
    final List<String> warnings = <String>[];
    if (recipes.isEmpty) {
      return const MealGenerationResult(
        proposals: <GeneratedMealProposal>[],
        warnings: <String>[
          'Your recipe library is empty. Add safe family recipes before '
              'generating a weekly menu.',
        ],
        excludedForAllergyCount: 0,
        estimatedTotalCostMinor: 0,
        hasReliableCostData: false,
        hasNutritionData: false,
      );
    }

    final Map<String, String> memberNames = <String, String>{
      for (final FamilyMember m in members) m.id: m.name,
    };

    // 1. HARD ALLERGY SAFETY FILTER (highest priority — never overridden).
    final List<Recipe> safeRecipes = <Recipe>[];
    final Map<String, SafetyCheckResult> safetyMap =
        <String, SafetyCheckResult>{};
    int excludedForAllergy = 0;

    for (final Recipe recipe in recipes) {
      final SafetyCheckResult check = safetyService.checkRecipe(
        recipe: recipe,
        recipeIngredients: ingredientsByRecipeId[recipe.id] ?? const <Ingredient>[],
        familyAllergies: familyAllergies,
        memberNamesById: memberNames,
      );
      safetyMap[recipe.id] = check;
      if (check.isBlocked) {
        excludedForAllergy++;
      } else {
        safeRecipes.add(recipe);
      }
    }

    if (excludedForAllergy > 0) {
      warnings.add(
        '$excludedForAllergy recipe(s) excluded automatically due to family '
        'allergy restrictions.',
      );
    }

    if (safeRecipes.isEmpty) {
      warnings.add(
        'No allergy-safe recipes remain. MealMatrix will never override '
        'allergy safety. Add safe recipes to continue.',
      );
      return MealGenerationResult(
        proposals: const <GeneratedMealProposal>[],
        warnings: warnings,
        excludedForAllergyCount: excludedForAllergy,
        estimatedTotalCostMinor: 0,
        hasReliableCostData: false,
        hasNutritionData: false,
      );
    }

    // Determine strictest household diet rule (or explicit override).
    String requiredDiet = options.preferredDiet ?? '';
    if (requiredDiet.isEmpty && members.isNotEmpty) {
      for (final FamilyMember m in members.where((m) => m.isActive)) {
        if (_dietStrictness(m.dietType) > _dietStrictness(requiredDiet)) {
          requiredDiet = m.dietType;
        }
      }
    }

    final Set<String> liked = familyPreferences
        .where((p) => p.preferenceType == 'like')
        .map((p) => p.value.toLowerCase())
        .toSet();
    final Set<String> disliked = familyPreferences
        .where((p) => p.preferenceType == 'dislike')
        .map((p) => p.value.toLowerCase())
        .toSet();

    final Map<String, int> historyCounts = <String, int>{};
    for (final MealHistory h in recentHistory) {
      historyCounts[h.recipeId] = (historyCounts[h.recipeId] ?? 0) + 1;
    }

    final Map<String, int> usedThisWeek = <String, int>{};
    final Map<int, Set<String>> usedByDay = <int, Set<String>>{};
    for (final GeneratedMealProposal p in existingProposals) {
      usedThisWeek[p.recipe.id] = (usedThisWeek[p.recipe.id] ?? 0) + 1;
      usedByDay.putIfAbsent(p.dayIndex, () => <String>{}).add(p.recipe.id);
    }

    final int totalSlots =
        options.selectedDays.length * options.selectedSlots.length;
    final int? targetPerMealBudget =
        (options.weeklyBudgetMinor != null && totalSlots > 0)
            ? options.weeklyBudgetMinor! ~/ totalSlots
            : null;

    final List<GeneratedMealProposal> results = <GeneratedMealProposal>[];
    int missingCostCount = 0;
    int withNutritionCount = 0;
    int totalEstimatedCost = 0;
    bool repeatedWarningAdded = false;

    for (final int day in options.selectedDays) {
      final String dayType = options.dayTypesByIndex[day] ?? 'regular';
      for (final String slot in options.selectedSlots) {
        // 2–4. Filter by diet, meal category & fasting/festival rules.
        List<Recipe> candidates = safeRecipes
            .where((r) =>
                _isDietCompatible(r.dietType, requiredDiet) &&
                r.mealSlot == slot)
            .toList(growable: true);

        if (dayType == 'fasting') {
          final List<Recipe> fastingOnly =
              candidates.where((r) => r.isFastingFriendly).toList();
          if (fastingOnly.isNotEmpty) {
            candidates = fastingOnly;
          } else {
            warnings.add(
              'No fasting-friendly $slot recipe found for day ${day + 1}; '
              'used compatible allergy-safe fallback.',
            );
          }
        }

        if (candidates.isEmpty) {
          warnings.add(
            'No compatible allergy-safe $slot recipe available for day '
            '${day + 1}. Slot left empty.',
          );
          continue;
        }

        // 5–9. Score deterministically.
        Recipe best = candidates.first;
        double bestScore = -1e9;
        String bestReason = 'Safe match';

        for (final Recipe r in candidates) {
          double score = 0;
          final List<String> reasons = <String>['Allergy-safe'];
          final String titleLower = r.titleEn.toLowerCase();
          final List<Ingredient> ings =
              ingredientsByRecipeId[r.id] ?? const <Ingredient>[];

          // Festival bonus.
          if (dayType == 'festival' && r.isFestivalSpecial) {
            score += 35;
            reasons.add('festival special');
          }

          // Likes bonus & dislikes penalty (never overrides safety).
          if (liked.any((l) => titleLower.contains(l))) {
            score += 20;
            reasons.add('family favorite');
          }
          final bool hitsDislike = disliked.any(
            (d) =>
                titleLower.contains(d) ||
                ings.any((i) => i.nameEn.toLowerCase().contains(d)),
          );
          if (hitsDislike) score -= 25;

          // Repetition prevention.
          final int weekUses = usedThisWeek[r.id] ?? 0;
          if (options.prioritizeVariety) {
            score -= weekUses * 45;
            if ((usedByDay[day - 1]?.contains(r.id) ?? false)) {
              score -= 30;
            }
          }
          final int histUses = historyCounts[r.id] ?? 0;
          score -= histUses * 10;

          // Nutrition balance bonus only when data exists.
          if (r.proteinG > 0 && r.calories > 0) {
            score += (r.proteinG.clamp(0, 30)) * 0.4;
          }

          // Prep time preference.
          if (options.maxPrepMinutes != null) {
            final int totalTime = r.prepMinutes + r.cookMinutes;
            if (totalTime <= options.maxPrepMinutes!) {
              score += 12;
              reasons.add('within prep time');
            } else {
              score -= 12;
            }
          }

          // Budget preference (scaled by servings).
          final double scale =
              options.servings / (r.servings > 0 ? r.servings : 1);
          final int scaledCost = (r.estimatedCostMinor * scale).round();
          if (targetPerMealBudget != null && r.estimatedCostMinor > 0) {
            if (scaledCost <= targetPerMealBudget) {
              score += 10;
              reasons.add('fits budget');
            } else {
              score -= 15;
            }
          }

          if (score > bestScore) {
            bestScore = score;
            best = r;
            bestReason = reasons.join(', ');
          }
        }

        if ((usedThisWeek[best.id] ?? 0) > 0 && !repeatedWarningAdded) {
          warnings.add(
            'Limited recipe pool caused some dishes to repeat across the week.',
          );
          repeatedWarningAdded = true;
        }

        final double bestScale =
            options.servings / (best.servings > 0 ? best.servings : 1);
        final int cost = (best.estimatedCostMinor * bestScale).round();
        if (best.estimatedCostMinor <= 0) missingCostCount++;
        if (best.calories > 0) withNutritionCount++;
        totalEstimatedCost += cost;

        usedThisWeek[best.id] = (usedThisWeek[best.id] ?? 0) + 1;
        usedByDay.putIfAbsent(day, () => <String>{}).add(best.id);

        results.add(
          GeneratedMealProposal(
            dayIndex: day,
            mealSlot: slot,
            dayType: dayType,
            recipe: best,
            servings: options.servings,
            estimatedCostMinor: cost,
            safety: safetyMap[best.id]!,
            rationale: bestReason,
          ),
        );
      }
    }

    final bool hasReliableCost = results.isNotEmpty && missingCostCount == 0;
    if (!hasReliableCost && options.weeklyBudgetMinor != null) {
      warnings.add(
        'Some recipes lack estimated cost data, so budget compliance cannot '
        'be guaranteed.',
      );
    }
    if (withNutritionCount == 0 && results.isNotEmpty) {
      warnings.add(
        'Selected recipes have no nutrition data recorded yet; totals are '
        'unavailable.',
      );
    }

    return MealGenerationResult(
      proposals: results,
      warnings: warnings,
      excludedForAllergyCount: excludedForAllergy,
      estimatedTotalCostMinor: totalEstimatedCost,
      hasReliableCostData: hasReliableCost,
      hasNutritionData: withNutritionCount > 0,
    );
  }
}
