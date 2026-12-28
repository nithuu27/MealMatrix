import 'dart:math';
import '../../../core/database/database_driver.dart';
import '../../../core/database/meal_matrix_entities.dart';
import '../../../core/database/repositories/entity_repositories.dart';
import '../../preferences/domain/ingredient_safety_service.dart';

/// Standard recipe categories supported by MealMatrix.
abstract final class RecipeCategories {
  static const List<String> cuisines = <String>[
    'South Indian',
    'Traditional Tamil',
    'North Indian',
    'Chinese',
    'Continental',
    'Festival Special',
    'Dessert',
    'Snack',
  ];

  static const List<String> mealSlots = <String>[
    'breakfast',
    'lunch',
    'dinner',
    'snack',
  ];

  static const List<String> dietTypes = <String>[
    'Vegetarian',
    'Vegan',
    'Eggetarian',
    'Non-Vegetarian',
    'Jain',
  ];
}

/// Ingredient row joined with its display metadata for UI and scaling.
class RecipeIngredientDetail {
  const RecipeIngredientDetail({
    required this.link,
    required this.ingredient,
  });

  final RecipeIngredient link;
  final Ingredient ingredient;

  double scaledQuantity({
    required int baseServings,
    required int targetServings,
  }) {
    final int safeBase = baseServings > 0 ? baseServings : 1;
    final int safeTarget = targetServings > 0 ? targetServings : 1;
    final double raw = link.quantity * (safeTarget / safeBase);
    return (raw * 100).round() / 100.0;
  }
}

/// Hydrated recipe bundle with linked ingredients, ordered steps & safety result.
class RecipeDetails {
  const RecipeDetails({
    required this.recipe,
    required this.ingredients,
    required this.steps,
    this.safety,
    this.isFavorite = false,
  });

  final Recipe recipe;
  final List<RecipeIngredientDetail> ingredients;
  final List<CookingStep> steps;
  final SafetyCheckResult? safety;
  final bool isFavorite;

  bool get hasNutrition =>
      recipe.calories > 0 ||
      recipe.proteinG > 0 ||
      recipe.carbsG > 0 ||
      recipe.fatG > 0;
}

/// Draft ingredient entry from the Recipe Editor form.
class RecipeIngredientDraft {
  const RecipeIngredientDraft({
    required this.name,
    required this.quantity,
    required this.unit,
    this.category = 'pantry',
    this.isOptional = false,
    this.allergenTag,
  });

  final String name;
  final double quantity;
  final String unit;
  final String category;
  final bool isOptional;
  final String? allergenTag;
}

/// Draft cooking step entry from the Recipe Editor form.
class CookingStepDraft {
  const CookingStepDraft({
    required this.instruction,
    this.timerSeconds = 0,
    this.tip,
  });

  final String instruction;
  final int timerSeconds;
  final String? tip;
}

/// Real CRUD service managing recipes, ingredients, steps, favorites & allergy checks.
class RecipeManagementService {
  RecipeManagementService(
    this._db, {
    IngredientSafetyService? safetyService,
    DateTime Function()? clock,
    Random? random,
  })  : _safety = safetyService ?? const IngredientSafetyService(),
        _clock = clock ?? DateTime.now,
        _random = random ?? Random.secure();

  final MealMatrixDatabaseService _db;
  final IngredientSafetyService _safety;
  final DateTime Function() _clock;
  final Random _random;

  String _nowIso() => _clock().toUtc().toIso8601String();

  String _newId(String prefix) {
    final List<int> bytes = List<int>.generate(6, (_) => _random.nextInt(256));
    return '$prefix-${bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join()}';
  }

  Future<List<Ingredient>> searchIngredients(String query) {
    return _db.ingredients.list(
      query: DatabaseQuery(
        searchTerm: query,
        searchColumns: const <String>['name_en', 'name_ta', 'category'],
        sortBy: 'name_en',
      ),
    );
  }

  Future<RecipeDetails> getRecipeDetails(
    String recipeId, {
    String? familyId,
  }) async {
    final Recipe? recipe = await _db.recipes.getById(recipeId);
    if (recipe == null) {
      throw const MealMatrixDbException(
        DbErrorCode.notFound,
        'Recipe not found.',
      );
    }

    final List<RecipeIngredient> links =
        await _db.recipeIngredients.findByField('recipe_id', recipeId);
    final List<RecipeIngredientDetail> details = <RecipeIngredientDetail>[];
    final List<Ingredient> rawIngredients = <Ingredient>[];
    for (final RecipeIngredient link in links) {
      final Ingredient? ing = await _db.ingredients.getById(link.ingredientId);
      if (ing != null) {
        rawIngredients.add(ing);
        details.add(RecipeIngredientDetail(link: link, ingredient: ing));
      }
    }

    final List<CookingStep> steps = await _db.getOrderedStepsForRecipe(recipeId);

    SafetyCheckResult? safety;
    bool isFav = false;
    if (familyId != null) {
      final List<FamilyMember> members =
          await _db.members.findByField('family_id', familyId);
      final Map<String, String> namesById = <String, String>{
        for (final FamilyMember m in members) m.id: m.name,
      };
      final List<Allergy> familyAllergies = <Allergy>[];
      for (final FamilyMember m in members.where((m) => m.isActive)) {
        familyAllergies.addAll(
          await _db.allergies.findByField('member_id', m.id),
        );
      }
      safety = _safety.checkRecipe(
        recipe: recipe,
        recipeIngredients: rawIngredients,
        familyAllergies: familyAllergies,
        memberNamesById: namesById,
      );

      final List<Favorite> favs = await _db.favorites.list(
        query: DatabaseQuery(
          equals: <String, Object?>{
            'family_id': familyId,
            'recipe_id': recipeId,
          },
        ),
      );
      isFav = favs.isNotEmpty;
    }

    return RecipeDetails(
      recipe: recipe,
      ingredients: details,
      steps: steps,
      safety: safety,
      isFavorite: isFav,
    );
  }

  Future<List<Recipe>> browseRecipes({
    String? searchTerm,
    String? mealSlot,
    String? dietType,
    String? cuisine,
    String sortBy = 'title_en',
    bool descending = false,
  }) async {
    final List<Recipe> rows = await _db.recipes.list(
      query: DatabaseQuery(
        searchTerm: searchTerm,
        searchColumns: const <String>['title_en', 'title_ta', 'cuisine'],
        sortBy: sortBy,
        descending: descending,
      ),
    );
    return rows.where((r) {
      if (mealSlot != null && mealSlot.isNotEmpty && r.mealSlot != mealSlot) {
        return false;
      }
      if (dietType != null &&
          dietType.isNotEmpty &&
          r.dietType.toLowerCase() != dietType.toLowerCase()) {
        return false;
      }
      if (cuisine != null &&
          cuisine.isNotEmpty &&
          r.cuisine.toLowerCase() != cuisine.toLowerCase()) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  Future<RecipeDetails> saveRecipe({
    String? existingRecipeId,
    required String titleEn,
    String? titleTa,
    required String mealSlot,
    required String dietType,
    required String cuisine,
    required int prepMinutes,
    required int cookMinutes,
    required int servings,
    bool isFastingFriendly = false,
    bool isFestivalSpecial = false,
    bool isLeftoverFriendly = false,
    int estimatedCostMinor = 0,
    int calories = 0,
    double proteinG = 0,
    double carbsG = 0,
    double fatG = 0,
    double fiberG = 0,
    String allergenTags = '',
    List<RecipeIngredientDraft> ingredients = const <RecipeIngredientDraft>[],
    List<CookingStepDraft> steps = const <CookingStepDraft>[],
  }) async {
    final String now = _nowIso();

    final String savedId = await _db.driver.runTransaction<String>((_) async {
      final Recipe savedRecipe;
      if (existingRecipeId == null) {
        savedRecipe = await _db.recipes.create(
          Recipe(
            id: _newId('rec'),
            titleEn: titleEn,
            titleTa: titleTa,
            mealSlot: mealSlot,
            dietType: dietType,
            cuisine: cuisine,
            prepMinutes: prepMinutes,
            cookMinutes: cookMinutes,
            servings: servings,
            isFastingFriendly: isFastingFriendly,
            isFestivalSpecial: isFestivalSpecial,
            isLeftoverFriendly: isLeftoverFriendly,
            estimatedCostMinor: estimatedCostMinor,
            calories: calories,
            proteinG: proteinG,
            carbsG: carbsG,
            fatG: fatG,
            fiberG: fiberG,
            allergenTags: allergenTags,
            createdAtIso: now,
            updatedAtIso: now,
          ),
        );
      } else {
        final Recipe? current = await _db.recipes.getById(existingRecipeId);
        if (current == null) {
          throw const MealMatrixDbException(
            DbErrorCode.notFound,
            'Recipe to update could not be found.',
          );
        }
        savedRecipe = await _db.recipes.update(
          Recipe(
            id: current.id,
            titleEn: titleEn,
            titleTa: titleTa,
            mealSlot: mealSlot,
            dietType: dietType,
            cuisine: cuisine,
            prepMinutes: prepMinutes,
            cookMinutes: cookMinutes,
            servings: servings,
            isFastingFriendly: isFastingFriendly,
            isFestivalSpecial: isFestivalSpecial,
            isLeftoverFriendly: isLeftoverFriendly,
            estimatedCostMinor: estimatedCostMinor,
            calories: calories,
            proteinG: proteinG,
            carbsG: carbsG,
            fatG: fatG,
            fiberG: fiberG,
            allergenTags: allergenTags,
            createdAtIso: current.createdAtIso,
            updatedAtIso: now,
          ),
        );

        for (final RecipeIngredient oldLink
            in await _db.recipeIngredients.findByField('recipe_id', savedRecipe.id)) {
          await _db.recipeIngredients.delete(oldLink.id);
        }
        for (final CookingStep oldStep
            in await _db.cookingSteps.findByField('recipe_id', savedRecipe.id)) {
          await _db.cookingSteps.delete(oldStep.id);
        }
      }

      // Upsert ingredients by (name_en, default_unit) to prevent duplicates.
      final Set<String> linkedIds = <String>{};
      for (final RecipeIngredientDraft draft in ingredients) {
        final String cleanName = sanitizeText(draft.name);
        final String cleanUnit = sanitizeText(draft.unit);
        if (cleanName.isEmpty || cleanUnit.isEmpty || draft.quantity <= 0) {
          continue;
        }
        final List<Ingredient> matches = await _db.ingredients.list(
          query: DatabaseQuery(
            equals: <String, Object?>{
              'name_en': cleanName,
              'default_unit': cleanUnit,
            },
          ),
        );
        final Ingredient ingredient = matches.isNotEmpty
            ? matches.first
            : await _db.ingredients.create(
                Ingredient(
                  id: _newId('ing'),
                  nameEn: cleanName,
                  category: draft.category,
                  defaultUnit: cleanUnit,
                  allergenTag: draft.allergenTag,
                  createdAtIso: now,
                  updatedAtIso: now,
                ),
              );

        if (linkedIds.add(ingredient.id)) {
          await _db.recipeIngredients.create(
            RecipeIngredient(
              id: _newId('ri'),
              recipeId: savedRecipe.id,
              ingredientId: ingredient.id,
              quantity: draft.quantity,
              unit: cleanUnit,
              isOptional: draft.isOptional,
              createdAtIso: now,
              updatedAtIso: now,
            ),
          );
        }
      }

      int order = 1;
      for (final CookingStepDraft step in steps) {
        final String text = sanitizeText(step.instruction);
        if (text.isEmpty) continue;
        await _db.cookingSteps.create(
          CookingStep(
            id: _newId('stp'),
            recipeId: savedRecipe.id,
            stepOrder: order++,
            instructionEn: text,
            timerSeconds: step.timerSeconds < 0 ? 0 : step.timerSeconds,
            tipEn: step.tip,
            createdAtIso: now,
            updatedAtIso: now,
          ),
        );
      }

      return savedRecipe.id;
    });

    return getRecipeDetails(savedId);
  }

  Future<bool> toggleFavorite({
    required String familyId,
    required String recipeId,
  }) async {
    final List<Favorite> existing = await _db.favorites.list(
      query: DatabaseQuery(
        equals: <String, Object?>{
          'family_id': familyId,
          'recipe_id': recipeId,
        },
      ),
    );
    if (existing.isNotEmpty) {
      await _db.favorites.delete(existing.first.id);
      return false;
    }
    final String now = _nowIso();
    await _db.favorites.create(
      Favorite(
        id: _newId('fav'),
        familyId: familyId,
        recipeId: recipeId,
        createdAtIso: now,
        updatedAtIso: now,
      ),
    );
    return true;
  }

  /// Safely deletes a recipe while protecting active planned meals.
  Future<bool> deleteRecipe(String recipeId) async {
    final List<Meal> referencingMeals =
        await _db.meals.findByField('recipe_id', recipeId);
    if (referencingMeals.isNotEmpty) {
      throw const MealMatrixDbException(
        DbErrorCode.foreignKeyViolation,
        'This recipe is currently assigned to a meal plan. Replace or remove '
        'it from the planner before deleting.',
      );
    }
    return _db.recipes.delete(recipeId);
  }
}
