/// Official MealMatrix offline database schema definition (SQLite syntax).
///
/// Platform strategy:
/// - **Android:** Bind `sqflite` to [DatabaseDriver].
/// - **Flutter Web:** Bind `sqflite_common_ffi_web` (WASM + IndexedDB) to
///   [DatabaseDriver] — plain `sqflite` does NOT run on Web.
/// - **Host unit tests / pre-SDK scaffold:** [LocalStructuredDatabase] enforces
///   the same 19 tables, unique keys, and foreign-key behaviours in memory.
abstract final class MealMatrixSchema {
  static const int currentVersion = 2;
  static const String databaseFileName = 'mealmatrix.db';

  // ── Table Name Constants (19 Required Entities) ──────────────────────────
  static const String admins = 'admins';
  static const String families = 'families';
  static const String familyMembers = 'family_members';
  static const String foodPreferences = 'food_preferences';
  static const String allergies = 'allergies';
  static const String recipes = 'recipes';
  static const String ingredients = 'ingredients';
  static const String recipeIngredients = 'recipe_ingredients';
  static const String weeklyPlans = 'weekly_plans';
  static const String meals = 'meals';
  static const String mealHistory = 'meal_history';
  static const String shoppingItems = 'shopping_items';
  static const String nutritionRecords = 'nutrition_records';
  static const String budgets = 'budgets';
  static const String festivals = 'festivals';
  static const String fastingDays = 'fasting_days';
  static const String cookingSteps = 'cooking_steps';
  static const String favorites = 'favorites';
  static const String appSettings = 'app_settings';

  static const List<String> allTables = <String>[
    admins,
    families,
    familyMembers,
    foodPreferences,
    allergies,
    recipes,
    ingredients,
    recipeIngredients,
    weeklyPlans,
    meals,
    mealHistory,
    shoppingItems,
    nutritionRecords,
    budgets,
    festivals,
    fastingDays,
    cookingSteps,
    favorites,
    appSettings,
  ];

  /// Ordered SQLite DDL statements executed on fresh database creation.
  static const List<String> createTableStatements = <String>[
    'PRAGMA foreign_keys = ON;',

    '''
    CREATE TABLE IF NOT EXISTS admins (
      id TEXT PRIMARY KEY NOT NULL,
      full_name TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE,
      country_code TEXT NOT NULL,
      mobile_number TEXT NOT NULL,
      password_hash TEXT NOT NULL,
      password_salt TEXT NOT NULL,
      hash_iterations INTEGER NOT NULL,
      recovery_code_hash TEXT NOT NULL,
      recovery_code_salt TEXT NOT NULL,
      accepted_terms_at TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS families (
      id TEXT PRIMARY KEY NOT NULL,
      admin_id TEXT NOT NULL,
      name TEXT NOT NULL,
      description TEXT,
      expected_members INTEGER NOT NULL DEFAULT 4 CHECK(expected_members >= 1),
      region TEXT,
      family_code TEXT UNIQUE,
      currency_code TEXT NOT NULL DEFAULT 'INR',
      default_servings INTEGER NOT NULL DEFAULT 4 CHECK(default_servings >= 1),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (admin_id) REFERENCES admins(id) ON DELETE CASCADE
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS family_members (
      id TEXT PRIMARY KEY NOT NULL,
      family_id TEXT NOT NULL,
      name TEXT NOT NULL,
      relationship TEXT NOT NULL DEFAULT 'Other',
      age_group TEXT NOT NULL,
      diet_type TEXT NOT NULL,
      portion_factor REAL NOT NULL DEFAULT 1.0 CHECK(portion_factor > 0),
      daily_calorie_target INTEGER NOT NULL DEFAULT 2000 CHECK(daily_calorie_target >= 500),
      spice_level TEXT NOT NULL DEFAULT 'medium',
      notes TEXT,
      is_active INTEGER NOT NULL DEFAULT 1 CHECK(is_active IN (0, 1)),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS food_preferences (
      id TEXT PRIMARY KEY NOT NULL,
      member_id TEXT NOT NULL,
      preference_type TEXT NOT NULL CHECK(preference_type IN ('like', 'dislike', 'cuisine')),
      value TEXT NOT NULL,
      weight INTEGER NOT NULL DEFAULT 1 CHECK(weight BETWEEN 1 AND 5),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(member_id, preference_type, value),
      FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS allergies (
      id TEXT PRIMARY KEY NOT NULL,
      member_id TEXT NOT NULL,
      allergen_name TEXT NOT NULL,
      severity TEXT NOT NULL CHECK(severity IN ('mild', 'moderate', 'severe')),
      notes TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(member_id, allergen_name),
      FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS recipes (
      id TEXT PRIMARY KEY NOT NULL,
      title_en TEXT NOT NULL,
      title_ta TEXT,
      meal_slot TEXT NOT NULL CHECK(meal_slot IN ('breakfast', 'lunch', 'dinner', 'snack')),
      diet_type TEXT NOT NULL,
      cuisine TEXT NOT NULL DEFAULT 'South Indian',
      prep_minutes INTEGER NOT NULL DEFAULT 15 CHECK(prep_minutes >= 0),
      cook_minutes INTEGER NOT NULL DEFAULT 20 CHECK(cook_minutes >= 0),
      servings INTEGER NOT NULL DEFAULT 4 CHECK(servings >= 1),
      is_fasting_friendly INTEGER NOT NULL DEFAULT 0 CHECK(is_fasting_friendly IN (0, 1)),
      is_festival_special INTEGER NOT NULL DEFAULT 0 CHECK(is_festival_special IN (0, 1)),
      is_leftover_friendly INTEGER NOT NULL DEFAULT 0 CHECK(is_leftover_friendly IN (0, 1)),
      estimated_cost_minor INTEGER NOT NULL DEFAULT 0 CHECK(estimated_cost_minor >= 0),
      calories INTEGER NOT NULL DEFAULT 0 CHECK(calories >= 0),
      protein_g REAL NOT NULL DEFAULT 0 CHECK(protein_g >= 0),
      carbs_g REAL NOT NULL DEFAULT 0 CHECK(carbs_g >= 0),
      fat_g REAL NOT NULL DEFAULT 0 CHECK(fat_g >= 0),
      fiber_g REAL NOT NULL DEFAULT 0 CHECK(fiber_g >= 0),
      allergen_tags TEXT NOT NULL DEFAULT '',
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS ingredients (
      id TEXT PRIMARY KEY NOT NULL,
      name_en TEXT NOT NULL,
      name_ta TEXT,
      category TEXT NOT NULL CHECK(category IN ('produce', 'grains', 'dairy', 'protein', 'spices', 'pantry')),
      default_unit TEXT NOT NULL,
      unit_cost_minor INTEGER NOT NULL DEFAULT 0 CHECK(unit_cost_minor >= 0),
      shelf_life_days INTEGER NOT NULL DEFAULT 7 CHECK(shelf_life_days >= 1),
      allergen_tag TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(name_en, default_unit)
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS recipe_ingredients (
      id TEXT PRIMARY KEY NOT NULL,
      recipe_id TEXT NOT NULL,
      ingredient_id TEXT NOT NULL,
      quantity REAL NOT NULL CHECK(quantity > 0),
      unit TEXT NOT NULL,
      is_optional INTEGER NOT NULL DEFAULT 0 CHECK(is_optional IN (0, 1)),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(recipe_id, ingredient_id),
      FOREIGN KEY (recipe_id) REFERENCES recipes(id) ON DELETE CASCADE,
      FOREIGN KEY (ingredient_id) REFERENCES ingredients(id) ON DELETE RESTRICT
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS weekly_plans (
      id TEXT PRIMARY KEY NOT NULL,
      family_id TEXT NOT NULL,
      week_start_date TEXT NOT NULL,
      title TEXT NOT NULL,
      budget_limit_minor INTEGER NOT NULL DEFAULT 0 CHECK(budget_limit_minor >= 0),
      variety_score REAL NOT NULL DEFAULT 0 CHECK(variety_score BETWEEN 0 AND 100),
      status TEXT NOT NULL DEFAULT 'active' CHECK(status IN ('draft', 'active', 'archived')),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(family_id, week_start_date),
      FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS meals (
      id TEXT PRIMARY KEY NOT NULL,
      weekly_plan_id TEXT NOT NULL,
      day_index INTEGER NOT NULL CHECK(day_index BETWEEN 0 AND 6),
      meal_date TEXT NOT NULL,
      meal_slot TEXT NOT NULL CHECK(meal_slot IN ('breakfast', 'lunch', 'dinner')),
      recipe_id TEXT NOT NULL,
      servings INTEGER NOT NULL DEFAULT 4 CHECK(servings >= 1),
      day_type TEXT NOT NULL DEFAULT 'regular' CHECK(day_type IN ('regular', 'fasting', 'festival')),
      is_locked INTEGER NOT NULL DEFAULT 0 CHECK(is_locked IN (0, 1)),
      is_completed INTEGER NOT NULL DEFAULT 0 CHECK(is_completed IN (0, 1)),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(weekly_plan_id, day_index, meal_slot),
      FOREIGN KEY (weekly_plan_id) REFERENCES weekly_plans(id) ON DELETE CASCADE,
      FOREIGN KEY (recipe_id) REFERENCES recipes(id) ON DELETE RESTRICT
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS meal_history (
      id TEXT PRIMARY KEY NOT NULL,
      family_id TEXT NOT NULL,
      recipe_id TEXT NOT NULL,
      cooked_date TEXT NOT NULL,
      meal_slot TEXT NOT NULL CHECK(meal_slot IN ('breakfast', 'lunch', 'dinner')),
      servings_cooked INTEGER NOT NULL DEFAULT 1 CHECK(servings_cooked >= 1),
      rating INTEGER CHECK(rating IS NULL OR (rating BETWEEN 1 AND 5)),
      was_leftover INTEGER NOT NULL DEFAULT 0 CHECK(was_leftover IN (0, 1)),
      notes TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
      FOREIGN KEY (recipe_id) REFERENCES recipes(id) ON DELETE CASCADE
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS shopping_items (
      id TEXT PRIMARY KEY NOT NULL,
      weekly_plan_id TEXT NOT NULL,
      ingredient_id TEXT,
      name TEXT NOT NULL,
      quantity REAL NOT NULL CHECK(quantity >= 0),
      unit TEXT NOT NULL,
      category TEXT NOT NULL,
      estimated_cost_minor INTEGER NOT NULL DEFAULT 0 CHECK(estimated_cost_minor >= 0),
      actual_cost_minor INTEGER,
      is_checked INTEGER NOT NULL DEFAULT 0 CHECK(is_checked IN (0, 1)),
      is_custom INTEGER NOT NULL DEFAULT 0 CHECK(is_custom IN (0, 1)),
      wasted_quantity REAL NOT NULL DEFAULT 0 CHECK(wasted_quantity >= 0),
      waste_reason TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (weekly_plan_id) REFERENCES weekly_plans(id) ON DELETE CASCADE,
      FOREIGN KEY (ingredient_id) REFERENCES ingredients(id) ON DELETE SET NULL
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS nutrition_records (
      id TEXT PRIMARY KEY NOT NULL,
      weekly_plan_id TEXT NOT NULL,
      record_date TEXT NOT NULL,
      total_calories INTEGER NOT NULL DEFAULT 0 CHECK(total_calories >= 0),
      total_protein_g REAL NOT NULL DEFAULT 0 CHECK(total_protein_g >= 0),
      total_carbs_g REAL NOT NULL DEFAULT 0 CHECK(total_carbs_g >= 0),
      total_fat_g REAL NOT NULL DEFAULT 0 CHECK(total_fat_g >= 0),
      total_fiber_g REAL NOT NULL DEFAULT 0 CHECK(total_fiber_g >= 0),
      target_calories INTEGER NOT NULL DEFAULT 0 CHECK(target_calories >= 0),
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(weekly_plan_id, record_date),
      FOREIGN KEY (weekly_plan_id) REFERENCES weekly_plans(id) ON DELETE CASCADE
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS budgets (
      id TEXT PRIMARY KEY NOT NULL,
      family_id TEXT NOT NULL,
      period_type TEXT NOT NULL CHECK(period_type IN ('weekly', 'monthly')),
      period_start TEXT NOT NULL,
      limit_minor INTEGER NOT NULL CHECK(limit_minor >= 0),
      estimated_spend_minor INTEGER NOT NULL DEFAULT 0 CHECK(estimated_spend_minor >= 0),
      actual_spend_minor INTEGER NOT NULL DEFAULT 0 CHECK(actual_spend_minor >= 0),
      waste_cost_minor INTEGER NOT NULL DEFAULT 0 CHECK(waste_cost_minor >= 0),
      currency_code TEXT NOT NULL DEFAULT 'INR',
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(family_id, period_type, period_start),
      FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS festivals (
      id TEXT PRIMARY KEY NOT NULL,
      family_id TEXT,
      name_en TEXT NOT NULL,
      name_ta TEXT,
      event_date TEXT NOT NULL,
      is_recurring_yearly INTEGER NOT NULL DEFAULT 1 CHECK(is_recurring_yearly IN (0, 1)),
      preferred_cuisine TEXT,
      notes TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS fasting_days (
      id TEXT PRIMARY KEY NOT NULL,
      family_id TEXT NOT NULL,
      member_id TEXT,
      fast_date TEXT NOT NULL,
      recurrence TEXT NOT NULL DEFAULT 'none' CHECK(recurrence IN ('none', 'weekly', 'monthly')),
      rule_type TEXT NOT NULL CHECK(rule_type IN ('no_onion_garlic', 'sattvic', 'fruit_only', 'light_veg')),
      notes TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
      FOREIGN KEY (member_id) REFERENCES family_members(id) ON DELETE CASCADE
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS cooking_steps (
      id TEXT PRIMARY KEY NOT NULL,
      recipe_id TEXT NOT NULL,
      step_order INTEGER NOT NULL CHECK(step_order >= 1),
      instruction_en TEXT NOT NULL,
      instruction_ta TEXT,
      timer_seconds INTEGER NOT NULL DEFAULT 0 CHECK(timer_seconds >= 0),
      tip_en TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(recipe_id, step_order),
      FOREIGN KEY (recipe_id) REFERENCES recipes(id) ON DELETE CASCADE
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS favorites (
      id TEXT PRIMARY KEY NOT NULL,
      family_id TEXT NOT NULL,
      recipe_id TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      UNIQUE(family_id, recipe_id),
      FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
      FOREIGN KEY (recipe_id) REFERENCES recipes(id) ON DELETE CASCADE
    );
    ''',

    '''
    CREATE TABLE IF NOT EXISTS app_settings (
      id TEXT PRIMARY KEY NOT NULL,
      value TEXT NOT NULL,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );
    ''',

    // ── Indexes ────────────────────────────────────────────────────────────
    'CREATE INDEX IF NOT EXISTS idx_members_family ON family_members(family_id);',
    'CREATE INDEX IF NOT EXISTS idx_prefs_member ON food_preferences(member_id);',
    'CREATE INDEX IF NOT EXISTS idx_allergies_member ON allergies(member_id);',
    'CREATE INDEX IF NOT EXISTS idx_recipes_slot_diet ON recipes(meal_slot, diet_type);',
    'CREATE INDEX IF NOT EXISTS idx_meals_plan ON meals(weekly_plan_id, day_index);',
    'CREATE INDEX IF NOT EXISTS idx_history_family_date ON meal_history(family_id, cooked_date);',
    'CREATE INDEX IF NOT EXISTS idx_shopping_plan_cat ON shopping_items(weekly_plan_id, category);',
    'CREATE INDEX IF NOT EXISTS idx_cooking_recipe ON cooking_steps(recipe_id, step_order);',
  ];

  /// Referential integrity metadata shared with [LocalStructuredDatabase].
  static const Map<String, List<ForeignKeyRule>> foreignKeys =
      <String, List<ForeignKeyRule>>{
    families: <ForeignKeyRule>[
      ForeignKeyRule('admin_id', admins, ForeignKeyAction.cascade),
    ],
    familyMembers: <ForeignKeyRule>[
      ForeignKeyRule('family_id', families, ForeignKeyAction.cascade),
    ],
    foodPreferences: <ForeignKeyRule>[
      ForeignKeyRule('member_id', familyMembers, ForeignKeyAction.cascade),
    ],
    allergies: <ForeignKeyRule>[
      ForeignKeyRule('member_id', familyMembers, ForeignKeyAction.cascade),
    ],
    recipeIngredients: <ForeignKeyRule>[
      ForeignKeyRule('recipe_id', recipes, ForeignKeyAction.cascade),
      ForeignKeyRule('ingredient_id', ingredients, ForeignKeyAction.restrict),
    ],
    weeklyPlans: <ForeignKeyRule>[
      ForeignKeyRule('family_id', families, ForeignKeyAction.cascade),
    ],
    meals: <ForeignKeyRule>[
      ForeignKeyRule('weekly_plan_id', weeklyPlans, ForeignKeyAction.cascade),
      ForeignKeyRule('recipe_id', recipes, ForeignKeyAction.restrict),
    ],
    mealHistory: <ForeignKeyRule>[
      ForeignKeyRule('family_id', families, ForeignKeyAction.cascade),
      ForeignKeyRule('recipe_id', recipes, ForeignKeyAction.cascade),
    ],
    shoppingItems: <ForeignKeyRule>[
      ForeignKeyRule('weekly_plan_id', weeklyPlans, ForeignKeyAction.cascade),
      ForeignKeyRule('ingredient_id', ingredients, ForeignKeyAction.setNull),
    ],
    nutritionRecords: <ForeignKeyRule>[
      ForeignKeyRule('weekly_plan_id', weeklyPlans, ForeignKeyAction.cascade),
    ],
    budgets: <ForeignKeyRule>[
      ForeignKeyRule('family_id', families, ForeignKeyAction.cascade),
    ],
    festivals: <ForeignKeyRule>[
      ForeignKeyRule('family_id', families, ForeignKeyAction.cascade),
    ],
    fastingDays: <ForeignKeyRule>[
      ForeignKeyRule('family_id', families, ForeignKeyAction.cascade),
      ForeignKeyRule('member_id', familyMembers, ForeignKeyAction.cascade),
    ],
    cookingSteps: <ForeignKeyRule>[
      ForeignKeyRule('recipe_id', recipes, ForeignKeyAction.cascade),
    ],
    favorites: <ForeignKeyRule>[
      ForeignKeyRule('family_id', families, ForeignKeyAction.cascade),
      ForeignKeyRule('recipe_id', recipes, ForeignKeyAction.cascade),
    ],
  };

  /// Composite unique constraints enforced across all implementations.
  static const Map<String, List<List<String>>> uniqueConstraints =
      <String, List<List<String>>>{
    admins: <List<String>>[
      <String>['email'],
    ],
    foodPreferences: <List<String>>[
      <String>['member_id', 'preference_type', 'value'],
    ],
    allergies: <List<String>>[
      <String>['member_id', 'allergen_name'],
    ],
    ingredients: <List<String>>[
      <String>['name_en', 'default_unit'],
    ],
    recipeIngredients: <List<String>>[
      <String>['recipe_id', 'ingredient_id'],
    ],
    weeklyPlans: <List<String>>[
      <String>['family_id', 'week_start_date'],
    ],
    meals: <List<String>>[
      <String>['weekly_plan_id', 'day_index', 'meal_slot'],
    ],
    nutritionRecords: <List<String>>[
      <String>['weekly_plan_id', 'record_date'],
    ],
    budgets: <List<String>>[
      <String>['family_id', 'period_type', 'period_start'],
    ],
    cookingSteps: <List<String>>[
      <String>['recipe_id', 'step_order'],
    ],
    favorites: <List<String>>[
      <String>['family_id', 'recipe_id'],
    ],
  };
}

enum ForeignKeyAction { cascade, restrict, setNull }

class ForeignKeyRule {
  const ForeignKeyRule(this.column, this.parentTable, this.onDelete);

  final String column;
  final String parentTable;
  final ForeignKeyAction onDelete;
}
