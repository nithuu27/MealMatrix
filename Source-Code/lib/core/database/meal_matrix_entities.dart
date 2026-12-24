import 'database_driver.dart';

/// Base contract for validated database entities.
abstract interface class MealMatrixEntity {
  String get id;
  String get createdAtIso;
  String get updatedAtIso;
  Map<String, Object?> toMap();
  void validate();
}

/// Trims user-provided text and strips control characters safely.
String sanitizeText(String raw) =>
    raw.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), ' ').trim();

void _requireNonEmpty(String value, String field) {
  if (value.trim().isEmpty) {
    throw MealMatrixDbException(
      DbErrorCode.validationFailed,
      '$field cannot be empty.',
    );
  }
}

void _requireNonNegative(num value, String field) {
  if (value < 0) {
    throw MealMatrixDbException(
      DbErrorCode.validationFailed,
      '$field cannot be negative.',
    );
  }
}

/// 2. Family entity.
class Family implements MealMatrixEntity {
  const Family({
    required this.id,
    required this.adminId,
    required this.name,
    this.description,
    this.expectedMembers = 4,
    this.region,
    this.familyCode,
    this.currencyCode = 'INR',
    this.defaultServings = 4,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String adminId;
  final String name;
  final String? description;
  final int expectedMembers;
  final String? region;
  final String? familyCode;
  final String currencyCode;
  final int defaultServings;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'Family.id');
    _requireNonEmpty(adminId, 'Family.adminId');
    _requireNonEmpty(name, 'Family.name');
    if (expectedMembers < 1) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Expected members must be at least 1.',
      );
    }
    if (defaultServings < 1) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Default servings must be at least 1.',
      );
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'admin_id': adminId,
        'name': sanitizeText(name),
        'description':
            description == null ? null : sanitizeText(description!),
        'expected_members': expectedMembers,
        'region': region == null ? null : sanitizeText(region!),
        'family_code': familyCode,
        'currency_code': currencyCode.trim().toUpperCase(),
        'default_servings': defaultServings,
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory Family.fromMap(Map<String, Object?> map) => Family(
        id: map['id'] as String,
        adminId: map['admin_id'] as String,
        name: map['name'] as String,
        description: map['description'] as String?,
        expectedMembers: map['expected_members'] as int? ?? 4,
        region: map['region'] as String?,
        familyCode: map['family_code'] as String?,
        currencyCode: map['currency_code'] as String? ?? 'INR',
        defaultServings: map['default_servings'] as int? ?? 4,
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 3. FamilyMember entity.
class FamilyMember implements MealMatrixEntity {
  const FamilyMember({
    required this.id,
    required this.familyId,
    required this.name,
    this.relationship = 'Other',
    required this.ageGroup,
    required this.dietType,
    this.portionFactor = 1.0,
    this.dailyCalorieTarget = 2000,
    this.spiceLevel = 'medium',
    this.notes,
    this.isActive = true,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String familyId;
  final String name;
  final String relationship;
  final String ageGroup;
  final String dietType;
  final double portionFactor;
  final int dailyCalorieTarget;
  final String spiceLevel;
  final String? notes;
  final bool isActive;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'FamilyMember.id');
    _requireNonEmpty(familyId, 'FamilyMember.familyId');
    _requireNonEmpty(name, 'FamilyMember.name');
    if (portionFactor <= 0) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Portion factor must be greater than zero.',
      );
    }
    if (dailyCalorieTarget < 500) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Daily calorie target must be at least 500 kcal.',
      );
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'family_id': familyId,
        'name': sanitizeText(name),
        'relationship': sanitizeText(relationship),
        'age_group': sanitizeText(ageGroup),
        'diet_type': sanitizeText(dietType),
        'portion_factor': portionFactor,
        'daily_calorie_target': dailyCalorieTarget,
        'spice_level': sanitizeText(spiceLevel),
        'notes': notes == null ? null : sanitizeText(notes!),
        'is_active': isActive ? 1 : 0,
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory FamilyMember.fromMap(Map<String, Object?> map) => FamilyMember(
        id: map['id'] as String,
        familyId: map['family_id'] as String,
        name: map['name'] as String,
        relationship: map['relationship'] as String? ?? 'Other',
        ageGroup: map['age_group'] as String,
        dietType: map['diet_type'] as String,
        portionFactor: (map['portion_factor'] as num?)?.toDouble() ?? 1.0,
        dailyCalorieTarget: map['daily_calorie_target'] as int? ?? 2000,
        spiceLevel: map['spice_level'] as String? ?? 'medium',
        notes: map['notes'] as String?,
        isActive: (map['is_active'] as int? ?? 1) == 1,
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 4. FoodPreference entity.
class FoodPreference implements MealMatrixEntity {
  const FoodPreference({
    required this.id,
    required this.memberId,
    required this.preferenceType,
    required this.value,
    this.weight = 3,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String memberId;
  final String preferenceType; // like | dislike | cuisine
  final String value;
  final int weight;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'FoodPreference.id');
    _requireNonEmpty(memberId, 'FoodPreference.memberId');
    _requireNonEmpty(value, 'FoodPreference.value');
    if (weight < 1 || weight > 5) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Preference weight must be between 1 and 5.',
      );
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'member_id': memberId,
        'preference_type': preferenceType,
        'value': sanitizeText(value),
        'weight': weight,
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory FoodPreference.fromMap(Map<String, Object?> map) => FoodPreference(
        id: map['id'] as String,
        memberId: map['member_id'] as String,
        preferenceType: map['preference_type'] as String,
        value: map['value'] as String,
        weight: map['weight'] as int? ?? 3,
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 5. Allergy entity.
class Allergy implements MealMatrixEntity {
  const Allergy({
    required this.id,
    required this.memberId,
    required this.allergenName,
    required this.severity,
    this.notes,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String memberId;
  final String allergenName;
  final String severity; // mild | moderate | severe
  final String? notes;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'Allergy.id');
    _requireNonEmpty(memberId, 'Allergy.memberId');
    _requireNonEmpty(allergenName, 'Allergy.allergenName');
    const Set<String> valid = <String>{'mild', 'moderate', 'severe'};
    if (!valid.contains(severity)) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Allergy severity must be mild, moderate, or severe.',
      );
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'member_id': memberId,
        'allergen_name': sanitizeText(allergenName),
        'severity': severity,
        'notes': notes == null ? null : sanitizeText(notes!),
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory Allergy.fromMap(Map<String, Object?> map) => Allergy(
        id: map['id'] as String,
        memberId: map['member_id'] as String,
        allergenName: map['allergen_name'] as String,
        severity: map['severity'] as String,
        notes: map['notes'] as String?,
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 6. Recipe entity (bilingual English + Tamil ready).
class Recipe implements MealMatrixEntity {
  const Recipe({
    required this.id,
    required this.titleEn,
    this.titleTa,
    required this.mealSlot,
    required this.dietType,
    this.cuisine = 'South Indian',
    this.prepMinutes = 15,
    this.cookMinutes = 20,
    this.servings = 4,
    this.isFastingFriendly = false,
    this.isFestivalSpecial = false,
    this.isLeftoverFriendly = false,
    this.estimatedCostMinor = 0,
    this.calories = 0,
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
    this.fiberG = 0,
    this.allergenTags = '',
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String titleEn;
  final String? titleTa;
  final String mealSlot;
  final String dietType;
  final String cuisine;
  final int prepMinutes;
  final int cookMinutes;
  final int servings;
  final bool isFastingFriendly;
  final bool isFestivalSpecial;
  final bool isLeftoverFriendly;
  final int estimatedCostMinor;
  final int calories;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final double fiberG;
  final String allergenTags;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'Recipe.id');
    _requireNonEmpty(titleEn, 'Recipe.titleEn');
    _requireNonNegative(prepMinutes, 'prepMinutes');
    _requireNonNegative(cookMinutes, 'cookMinutes');
    _requireNonNegative(estimatedCostMinor, 'estimatedCostMinor');
    _requireNonNegative(calories, 'calories');
    if (servings < 1) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Recipe servings must be at least 1.',
      );
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'title_en': sanitizeText(titleEn),
        'title_ta': titleTa == null ? null : sanitizeText(titleTa!),
        'meal_slot': mealSlot,
        'diet_type': dietType,
        'cuisine': sanitizeText(cuisine),
        'prep_minutes': prepMinutes,
        'cook_minutes': cookMinutes,
        'servings': servings,
        'is_fasting_friendly': isFastingFriendly ? 1 : 0,
        'is_festival_special': isFestivalSpecial ? 1 : 0,
        'is_leftover_friendly': isLeftoverFriendly ? 1 : 0,
        'estimated_cost_minor': estimatedCostMinor,
        'calories': calories,
        'protein_g': proteinG,
        'carbs_g': carbsG,
        'fat_g': fatG,
        'fiber_g': fiberG,
        'allergen_tags': sanitizeText(allergenTags),
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory Recipe.fromMap(Map<String, Object?> map) => Recipe(
        id: map['id'] as String,
        titleEn: map['title_en'] as String,
        titleTa: map['title_ta'] as String?,
        mealSlot: map['meal_slot'] as String,
        dietType: map['diet_type'] as String,
        cuisine: map['cuisine'] as String? ?? 'South Indian',
        prepMinutes: map['prep_minutes'] as int? ?? 15,
        cookMinutes: map['cook_minutes'] as int? ?? 20,
        servings: map['servings'] as int? ?? 4,
        isFastingFriendly: (map['is_fasting_friendly'] as int? ?? 0) == 1,
        isFestivalSpecial: (map['is_festival_special'] as int? ?? 0) == 1,
        isLeftoverFriendly: (map['is_leftover_friendly'] as int? ?? 0) == 1,
        estimatedCostMinor: map['estimated_cost_minor'] as int? ?? 0,
        calories: map['calories'] as int? ?? 0,
        proteinG: (map['protein_g'] as num?)?.toDouble() ?? 0,
        carbsG: (map['carbs_g'] as num?)?.toDouble() ?? 0,
        fatG: (map['fat_g'] as num?)?.toDouble() ?? 0,
        fiberG: (map['fiber_g'] as num?)?.toDouble() ?? 0,
        allergenTags: map['allergen_tags'] as String? ?? '',
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 7. Ingredient entity.
class Ingredient implements MealMatrixEntity {
  const Ingredient({
    required this.id,
    required this.nameEn,
    this.nameTa,
    required this.category,
    required this.defaultUnit,
    this.unitCostMinor = 0,
    this.shelfLifeDays = 7,
    this.allergenTag,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String nameEn;
  final String? nameTa;
  final String category;
  final String defaultUnit;
  final int unitCostMinor;
  final int shelfLifeDays;
  final String? allergenTag;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'Ingredient.id');
    _requireNonEmpty(nameEn, 'Ingredient.nameEn');
    _requireNonEmpty(defaultUnit, 'Ingredient.defaultUnit');
    _requireNonNegative(unitCostMinor, 'unitCostMinor');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'name_en': sanitizeText(nameEn),
        'name_ta': nameTa == null ? null : sanitizeText(nameTa!),
        'category': category,
        'default_unit': sanitizeText(defaultUnit),
        'unit_cost_minor': unitCostMinor,
        'shelf_life_days': shelfLifeDays,
        'allergen_tag': allergenTag == null ? null : sanitizeText(allergenTag!),
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory Ingredient.fromMap(Map<String, Object?> map) => Ingredient(
        id: map['id'] as String,
        nameEn: map['name_en'] as String,
        nameTa: map['name_ta'] as String?,
        category: map['category'] as String,
        defaultUnit: map['default_unit'] as String,
        unitCostMinor: map['unit_cost_minor'] as int? ?? 0,
        shelfLifeDays: map['shelf_life_days'] as int? ?? 7,
        allergenTag: map['allergen_tag'] as String?,
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 8. RecipeIngredient join entity.
class RecipeIngredient implements MealMatrixEntity {
  const RecipeIngredient({
    required this.id,
    required this.recipeId,
    required this.ingredientId,
    required this.quantity,
    required this.unit,
    this.isOptional = false,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String recipeId;
  final String ingredientId;
  final double quantity;
  final String unit;
  final bool isOptional;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'RecipeIngredient.id');
    _requireNonEmpty(recipeId, 'RecipeIngredient.recipeId');
    _requireNonEmpty(ingredientId, 'RecipeIngredient.ingredientId');
    if (quantity <= 0) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Ingredient quantity must be greater than zero.',
      );
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'recipe_id': recipeId,
        'ingredient_id': ingredientId,
        'quantity': quantity,
        'unit': sanitizeText(unit),
        'is_optional': isOptional ? 1 : 0,
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory RecipeIngredient.fromMap(Map<String, Object?> map) =>
      RecipeIngredient(
        id: map['id'] as String,
        recipeId: map['recipe_id'] as String,
        ingredientId: map['ingredient_id'] as String,
        quantity: (map['quantity'] as num).toDouble(),
        unit: map['unit'] as String,
        isOptional: (map['is_optional'] as int? ?? 0) == 1,
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 9. WeeklyPlan entity.
class WeeklyPlan implements MealMatrixEntity {
  const WeeklyPlan({
    required this.id,
    required this.familyId,
    required this.weekStartDate,
    required this.title,
    this.budgetLimitMinor = 0,
    this.varietyScore = 0,
    this.status = 'active',
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String familyId;
  final String weekStartDate;
  final String title;
  final int budgetLimitMinor;
  final double varietyScore;
  final String status;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'WeeklyPlan.id');
    _requireNonEmpty(familyId, 'WeeklyPlan.familyId');
    _requireNonEmpty(weekStartDate, 'WeeklyPlan.weekStartDate');
    _requireNonNegative(budgetLimitMinor, 'budgetLimitMinor');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'family_id': familyId,
        'week_start_date': weekStartDate,
        'title': sanitizeText(title),
        'budget_limit_minor': budgetLimitMinor,
        'variety_score': varietyScore,
        'status': status,
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory WeeklyPlan.fromMap(Map<String, Object?> map) => WeeklyPlan(
        id: map['id'] as String,
        familyId: map['family_id'] as String,
        weekStartDate: map['week_start_date'] as String,
        title: map['title'] as String,
        budgetLimitMinor: map['budget_limit_minor'] as int? ?? 0,
        varietyScore: (map['variety_score'] as num?)?.toDouble() ?? 0,
        status: map['status'] as String? ?? 'active',
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 10. Meal entity.
class Meal implements MealMatrixEntity {
  const Meal({
    required this.id,
    required this.weeklyPlanId,
    required this.dayIndex,
    required this.mealDate,
    required this.mealSlot,
    required this.recipeId,
    this.servings = 4,
    this.dayType = 'regular',
    this.isLocked = false,
    this.isCompleted = false,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String weeklyPlanId;
  final int dayIndex;
  final String mealDate;
  final String mealSlot;
  final String recipeId;
  final int servings;
  final String dayType;
  final bool isLocked;
  final bool isCompleted;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'Meal.id');
    _requireNonEmpty(weeklyPlanId, 'Meal.weeklyPlanId');
    _requireNonEmpty(recipeId, 'Meal.recipeId');
    if (dayIndex < 0 || dayIndex > 6) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'dayIndex must be between 0 and 6.',
      );
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'weekly_plan_id': weeklyPlanId,
        'day_index': dayIndex,
        'meal_date': mealDate,
        'meal_slot': mealSlot,
        'recipe_id': recipeId,
        'servings': servings,
        'day_type': dayType,
        'is_locked': isLocked ? 1 : 0,
        'is_completed': isCompleted ? 1 : 0,
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory Meal.fromMap(Map<String, Object?> map) => Meal(
        id: map['id'] as String,
        weeklyPlanId: map['weekly_plan_id'] as String,
        dayIndex: map['day_index'] as int,
        mealDate: map['meal_date'] as String,
        mealSlot: map['meal_slot'] as String,
        recipeId: map['recipe_id'] as String,
        servings: map['servings'] as int? ?? 4,
        dayType: map['day_type'] as String? ?? 'regular',
        isLocked: (map['is_locked'] as int? ?? 0) == 1,
        isCompleted: (map['is_completed'] as int? ?? 0) == 1,
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 11. MealHistory entity.
class MealHistory implements MealMatrixEntity {
  const MealHistory({
    required this.id,
    required this.familyId,
    required this.recipeId,
    required this.cookedDate,
    required this.mealSlot,
    this.servingsCooked = 1,
    this.rating,
    this.wasLeftover = false,
    this.notes,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String familyId;
  final String recipeId;
  final String cookedDate;
  final String mealSlot;
  final int servingsCooked;
  final int? rating;
  final bool wasLeftover;
  final String? notes;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'MealHistory.id');
    _requireNonEmpty(familyId, 'MealHistory.familyId');
    _requireNonEmpty(recipeId, 'MealHistory.recipeId');
    if (rating != null && (rating! < 1 || rating! > 5)) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Rating must be between 1 and 5.',
      );
    }
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'family_id': familyId,
        'recipe_id': recipeId,
        'cooked_date': cookedDate,
        'meal_slot': mealSlot,
        'servings_cooked': servingsCooked,
        'rating': rating,
        'was_leftover': wasLeftover ? 1 : 0,
        'notes': notes == null ? null : sanitizeText(notes!),
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory MealHistory.fromMap(Map<String, Object?> map) => MealHistory(
        id: map['id'] as String,
        familyId: map['family_id'] as String,
        recipeId: map['recipe_id'] as String,
        cookedDate: map['cooked_date'] as String,
        mealSlot: map['meal_slot'] as String,
        servingsCooked: map['servings_cooked'] as int? ?? 1,
        rating: map['rating'] as int?,
        wasLeftover: (map['was_leftover'] as int? ?? 0) == 1,
        notes: map['notes'] as String?,
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 12. ShoppingItem entity.
class ShoppingItem implements MealMatrixEntity {
  const ShoppingItem({
    required this.id,
    required this.weeklyPlanId,
    this.ingredientId,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.category,
    this.estimatedCostMinor = 0,
    this.actualCostMinor,
    this.isChecked = false,
    this.isCustom = false,
    this.wastedQuantity = 0,
    this.wasteReason,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String weeklyPlanId;
  final String? ingredientId;
  final String name;
  final double quantity;
  final String unit;
  final String category;
  final int estimatedCostMinor;
  final int? actualCostMinor;
  final bool isChecked;
  final bool isCustom;
  final double wastedQuantity;
  final String? wasteReason;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'ShoppingItem.id');
    _requireNonEmpty(weeklyPlanId, 'ShoppingItem.weeklyPlanId');
    _requireNonEmpty(name, 'ShoppingItem.name');
    _requireNonNegative(quantity, 'quantity');
    _requireNonNegative(estimatedCostMinor, 'estimatedCostMinor');
    _requireNonNegative(wastedQuantity, 'wastedQuantity');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'weekly_plan_id': weeklyPlanId,
        'ingredient_id': ingredientId,
        'name': sanitizeText(name),
        'quantity': quantity,
        'unit': sanitizeText(unit),
        'category': category,
        'estimated_cost_minor': estimatedCostMinor,
        'actual_cost_minor': actualCostMinor,
        'is_checked': isChecked ? 1 : 0,
        'is_custom': isCustom ? 1 : 0,
        'wasted_quantity': wastedQuantity,
        'waste_reason': wasteReason == null ? null : sanitizeText(wasteReason!),
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory ShoppingItem.fromMap(Map<String, Object?> map) => ShoppingItem(
        id: map['id'] as String,
        weeklyPlanId: map['weekly_plan_id'] as String,
        ingredientId: map['ingredient_id'] as String?,
        name: map['name'] as String,
        quantity: (map['quantity'] as num).toDouble(),
        unit: map['unit'] as String,
        category: map['category'] as String,
        estimatedCostMinor: map['estimated_cost_minor'] as int? ?? 0,
        actualCostMinor: map['actual_cost_minor'] as int?,
        isChecked: (map['is_checked'] as int? ?? 0) == 1,
        isCustom: (map['is_custom'] as int? ?? 0) == 1,
        wastedQuantity: (map['wasted_quantity'] as num?)?.toDouble() ?? 0,
        wasteReason: map['waste_reason'] as String?,
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 13. NutritionRecord entity.
class NutritionRecord implements MealMatrixEntity {
  const NutritionRecord({
    required this.id,
    required this.weeklyPlanId,
    required this.recordDate,
    this.totalCalories = 0,
    this.totalProteinG = 0,
    this.totalCarbsG = 0,
    this.totalFatG = 0,
    this.totalFiberG = 0,
    this.targetCalories = 0,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String weeklyPlanId;
  final String recordDate;
  final int totalCalories;
  final double totalProteinG;
  final double totalCarbsG;
  final double totalFatG;
  final double totalFiberG;
  final int targetCalories;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'NutritionRecord.id');
    _requireNonEmpty(weeklyPlanId, 'NutritionRecord.weeklyPlanId');
    _requireNonNegative(totalCalories, 'totalCalories');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'weekly_plan_id': weeklyPlanId,
        'record_date': recordDate,
        'total_calories': totalCalories,
        'total_protein_g': totalProteinG,
        'total_carbs_g': totalCarbsG,
        'total_fat_g': totalFatG,
        'total_fiber_g': totalFiberG,
        'target_calories': targetCalories,
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory NutritionRecord.fromMap(Map<String, Object?> map) => NutritionRecord(
        id: map['id'] as String,
        weeklyPlanId: map['weekly_plan_id'] as String,
        recordDate: map['record_date'] as String,
        totalCalories: map['total_calories'] as int? ?? 0,
        totalProteinG: (map['total_protein_g'] as num?)?.toDouble() ?? 0,
        totalCarbsG: (map['total_carbs_g'] as num?)?.toDouble() ?? 0,
        totalFatG: (map['total_fat_g'] as num?)?.toDouble() ?? 0,
        totalFiberG: (map['total_fiber_g'] as num?)?.toDouble() ?? 0,
        targetCalories: map['target_calories'] as int? ?? 0,
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 14. Budget entity.
class Budget implements MealMatrixEntity {
  const Budget({
    required this.id,
    required this.familyId,
    required this.periodType,
    required this.periodStart,
    required this.limitMinor,
    this.estimatedSpendMinor = 0,
    this.actualSpendMinor = 0,
    this.wasteCostMinor = 0,
    this.currencyCode = 'INR',
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String familyId;
  final String periodType; // weekly | monthly
  final String periodStart;
  final int limitMinor;
  final int estimatedSpendMinor;
  final int actualSpendMinor;
  final int wasteCostMinor;
  final String currencyCode;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'Budget.id');
    _requireNonEmpty(familyId, 'Budget.familyId');
    _requireNonNegative(limitMinor, 'limitMinor');
    _requireNonNegative(estimatedSpendMinor, 'estimatedSpendMinor');
    _requireNonNegative(actualSpendMinor, 'actualSpendMinor');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'family_id': familyId,
        'period_type': periodType,
        'period_start': periodStart,
        'limit_minor': limitMinor,
        'estimated_spend_minor': estimatedSpendMinor,
        'actual_spend_minor': actualSpendMinor,
        'waste_cost_minor': wasteCostMinor,
        'currency_code': currencyCode.trim().toUpperCase(),
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory Budget.fromMap(Map<String, Object?> map) => Budget(
        id: map['id'] as String,
        familyId: map['family_id'] as String,
        periodType: map['period_type'] as String,
        periodStart: map['period_start'] as String,
        limitMinor: map['limit_minor'] as int,
        estimatedSpendMinor: map['estimated_spend_minor'] as int? ?? 0,
        actualSpendMinor: map['actual_spend_minor'] as int? ?? 0,
        wasteCostMinor: map['waste_cost_minor'] as int? ?? 0,
        currencyCode: map['currency_code'] as String? ?? 'INR',
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 15. Festival entity.
class Festival implements MealMatrixEntity {
  const Festival({
    required this.id,
    this.familyId,
    required this.nameEn,
    this.nameTa,
    required this.eventDate,
    this.isRecurringYearly = true,
    this.preferredCuisine,
    this.notes,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String? familyId;
  final String nameEn;
  final String? nameTa;
  final String eventDate;
  final bool isRecurringYearly;
  final String? preferredCuisine;
  final String? notes;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'Festival.id');
    _requireNonEmpty(nameEn, 'Festival.nameEn');
    _requireNonEmpty(eventDate, 'Festival.eventDate');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'family_id': familyId,
        'name_en': sanitizeText(nameEn),
        'name_ta': nameTa == null ? null : sanitizeText(nameTa!),
        'event_date': eventDate,
        'is_recurring_yearly': isRecurringYearly ? 1 : 0,
        'preferred_cuisine':
            preferredCuisine == null ? null : sanitizeText(preferredCuisine!),
        'notes': notes == null ? null : sanitizeText(notes!),
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory Festival.fromMap(Map<String, Object?> map) => Festival(
        id: map['id'] as String,
        familyId: map['family_id'] as String?,
        nameEn: map['name_en'] as String,
        nameTa: map['name_ta'] as String?,
        eventDate: map['event_date'] as String,
        isRecurringYearly: (map['is_recurring_yearly'] as int? ?? 1) == 1,
        preferredCuisine: map['preferred_cuisine'] as String?,
        notes: map['notes'] as String?,
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 16. FastingDay entity.
class FastingDay implements MealMatrixEntity {
  const FastingDay({
    required this.id,
    required this.familyId,
    this.memberId,
    required this.fastDate,
    this.recurrence = 'none',
    required this.ruleType,
    this.notes,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String familyId;
  final String? memberId;
  final String fastDate;
  final String recurrence;
  final String ruleType;
  final String? notes;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'FastingDay.id');
    _requireNonEmpty(familyId, 'FastingDay.familyId');
    _requireNonEmpty(fastDate, 'FastingDay.fastDate');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'family_id': familyId,
        'member_id': memberId,
        'fast_date': fastDate,
        'recurrence': recurrence,
        'rule_type': ruleType,
        'notes': notes == null ? null : sanitizeText(notes!),
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory FastingDay.fromMap(Map<String, Object?> map) => FastingDay(
        id: map['id'] as String,
        familyId: map['family_id'] as String,
        memberId: map['member_id'] as String?,
        fastDate: map['fast_date'] as String,
        recurrence: map['recurrence'] as String? ?? 'none',
        ruleType: map['rule_type'] as String,
        notes: map['notes'] as String?,
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 17. CookingStep entity.
class CookingStep implements MealMatrixEntity {
  const CookingStep({
    required this.id,
    required this.recipeId,
    required this.stepOrder,
    required this.instructionEn,
    this.instructionTa,
    this.timerSeconds = 0,
    this.tipEn,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String recipeId;
  final int stepOrder;
  final String instructionEn;
  final String? instructionTa;
  final int timerSeconds;
  final String? tipEn;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'CookingStep.id');
    _requireNonEmpty(recipeId, 'CookingStep.recipeId');
    _requireNonEmpty(instructionEn, 'CookingStep.instructionEn');
    if (stepOrder < 1) {
      throw const MealMatrixDbException(
        DbErrorCode.validationFailed,
        'Step order must be at least 1.',
      );
    }
    _requireNonNegative(timerSeconds, 'timerSeconds');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'recipe_id': recipeId,
        'step_order': stepOrder,
        'instruction_en': sanitizeText(instructionEn),
        'instruction_ta':
            instructionTa == null ? null : sanitizeText(instructionTa!),
        'timer_seconds': timerSeconds,
        'tip_en': tipEn == null ? null : sanitizeText(tipEn!),
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory CookingStep.fromMap(Map<String, Object?> map) => CookingStep(
        id: map['id'] as String,
        recipeId: map['recipe_id'] as String,
        stepOrder: map['step_order'] as int,
        instructionEn: map['instruction_en'] as String,
        instructionTa: map['instruction_ta'] as String?,
        timerSeconds: map['timer_seconds'] as int? ?? 0,
        tipEn: map['tip_en'] as String?,
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 18. Favorite entity.
class Favorite implements MealMatrixEntity {
  const Favorite({
    required this.id,
    required this.familyId,
    required this.recipeId,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String familyId;
  final String recipeId;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'Favorite.id');
    _requireNonEmpty(familyId, 'Favorite.familyId');
    _requireNonEmpty(recipeId, 'Favorite.recipeId');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'family_id': familyId,
        'recipe_id': recipeId,
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory Favorite.fromMap(Map<String, Object?> map) => Favorite(
        id: map['id'] as String,
        familyId: map['family_id'] as String,
        recipeId: map['recipe_id'] as String,
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}

/// 19. AppSetting key-value entity.
class AppSetting implements MealMatrixEntity {
  const AppSetting({
    required this.id,
    required this.value,
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  @override
  final String id;
  final String value;
  @override
  final String createdAtIso;
  @override
  final String updatedAtIso;

  @override
  void validate() {
    _requireNonEmpty(id, 'AppSetting.id');
  }

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'id': id,
        'value': value,
        'created_at': createdAtIso,
        'updated_at': updatedAtIso,
      };

  factory AppSetting.fromMap(Map<String, Object?> map) => AppSetting(
        id: map['id'] as String,
        value: map['value'] as String,
        createdAtIso: map['created_at'] as String,
        updatedAtIso: map['updated_at'] as String,
      );
}
