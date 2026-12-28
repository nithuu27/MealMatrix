-- MealMatrix MySQL 8 Schema (Flyway V1)
-- Never store plain-text passwords; password_hash stores BCrypt hashes only.

CREATE TABLE users (
    id VARCHAR(36) PRIMARY KEY,
    full_name VARCHAR(120) NOT NULL,
    email VARCHAR(190) NOT NULL UNIQUE,
    country_code VARCHAR(10) NOT NULL DEFAULT '+91',
    mobile_number VARCHAR(24) NOT NULL UNIQUE,
    password_hash VARCHAR(100) NOT NULL,
    role VARCHAR(20) NOT NULL DEFAULT 'MEMBER',
    active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE auth_sessions (
    id VARCHAR(36) PRIMARY KEY,
    user_id VARCHAR(36) NOT NULL,
    token_id VARCHAR(64) NOT NULL UNIQUE,
    expires_at TIMESTAMP NOT NULL,
    revoked BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_sessions_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE INDEX idx_auth_sessions_user ON auth_sessions(user_id);

CREATE TABLE families (
    id VARCHAR(36) PRIMARY KEY,
    owner_user_id VARCHAR(36) NOT NULL,
    name VARCHAR(140) NOT NULL,
    description VARCHAR(500),
    expected_members INT NOT NULL DEFAULT 4,
    region VARCHAR(120),
    currency_code VARCHAR(10) NOT NULL DEFAULT 'INR',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_families_owner FOREIGN KEY (owner_user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE family_memberships (
    id VARCHAR(36) PRIMARY KEY,
    family_id VARCHAR(36) NOT NULL,
    user_id VARCHAR(36) NOT NULL,
    member_role VARCHAR(20) NOT NULL DEFAULT 'MEMBER',
    joined_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_family_user UNIQUE (family_id, user_id),
    CONSTRAINT fk_membership_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    CONSTRAINT fk_membership_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE family_join_codes (
    id VARCHAR(36) PRIMARY KEY,
    family_id VARCHAR(36) NOT NULL,
    code VARCHAR(20) NOT NULL UNIQUE,
    active BOOLEAN NOT NULL DEFAULT TRUE,
    expires_at TIMESTAMP NOT NULL,
    created_by_user_id VARCHAR(36) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_joincode_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    CONSTRAINT fk_joincode_creator FOREIGN KEY (created_by_user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE INDEX idx_join_code_lookup ON family_join_codes(code, active);

CREATE TABLE family_member_profiles (
    id VARCHAR(36) PRIMARY KEY,
    family_id VARCHAR(36) NOT NULL,
    user_id VARCHAR(36),
    display_name VARCHAR(120) NOT NULL,
    relationship VARCHAR(60) NOT NULL DEFAULT 'Member',
    age_group VARCHAR(40) NOT NULL DEFAULT 'Adult',
    diet_type VARCHAR(40) NOT NULL DEFAULT 'Vegetarian',
    portion_factor DOUBLE NOT NULL DEFAULT 1.0,
    daily_calorie_target INT NOT NULL DEFAULT 2000,
    preferences_csv VARCHAR(500),
    dislikes_csv VARCHAR(500),
    allergies_csv VARCHAR(500),
    notes VARCHAR(500),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_member_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    CONSTRAINT fk_member_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL
);
CREATE INDEX idx_member_profiles_family ON family_member_profiles(family_id);

CREATE TABLE recipes (
    id VARCHAR(36) PRIMARY KEY,
    family_id VARCHAR(36) NOT NULL,
    title_en VARCHAR(180) NOT NULL,
    title_ta VARCHAR(180),
    meal_slot VARCHAR(20) NOT NULL,
    diet_type VARCHAR(40) NOT NULL,
    cuisine VARCHAR(80) NOT NULL DEFAULT 'South Indian',
    prep_minutes INT NOT NULL DEFAULT 15,
    cook_minutes INT NOT NULL DEFAULT 20,
    servings INT NOT NULL DEFAULT 4,
    is_fasting_friendly BOOLEAN NOT NULL DEFAULT FALSE,
    is_festival_special BOOLEAN NOT NULL DEFAULT FALSE,
    estimated_cost_minor INT NOT NULL DEFAULT 0,
    calories INT NOT NULL DEFAULT 0,
    protein_g DOUBLE NOT NULL DEFAULT 0,
    carbs_g DOUBLE NOT NULL DEFAULT 0,
    fat_g DOUBLE NOT NULL DEFAULT 0,
    fiber_g DOUBLE NOT NULL DEFAULT 0,
    allergen_tags VARCHAR(400) NOT NULL DEFAULT '',
    ingredients_json TEXT,
    steps_json TEXT,
    is_favorite BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_recipes_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE
);
CREATE INDEX idx_recipes_family_slot ON recipes(family_id, meal_slot);

CREATE TABLE weekly_plans (
    id VARCHAR(36) PRIMARY KEY,
    family_id VARCHAR(36) NOT NULL,
    week_start_date VARCHAR(10) NOT NULL,
    title VARCHAR(160) NOT NULL,
    budget_limit_minor INT NOT NULL DEFAULT 0,
    status VARCHAR(20) NOT NULL DEFAULT 'active',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_family_week UNIQUE (family_id, week_start_date),
    CONSTRAINT fk_plans_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE
);

CREATE TABLE meals (
    id VARCHAR(36) PRIMARY KEY,
    weekly_plan_id VARCHAR(36) NOT NULL,
    day_index INT NOT NULL,
    meal_date VARCHAR(10) NOT NULL,
    meal_slot VARCHAR(20) NOT NULL,
    recipe_id VARCHAR(36) NOT NULL,
    servings INT NOT NULL DEFAULT 4,
    day_type VARCHAR(20) NOT NULL DEFAULT 'regular',
    is_locked BOOLEAN NOT NULL DEFAULT FALSE,
    is_completed BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_plan_day_slot UNIQUE (weekly_plan_id, day_index, meal_slot),
    CONSTRAINT fk_meals_plan FOREIGN KEY (weekly_plan_id) REFERENCES weekly_plans(id) ON DELETE CASCADE,
    CONSTRAINT fk_meals_recipe FOREIGN KEY (recipe_id) REFERENCES recipes(id) ON DELETE RESTRICT
);

CREATE TABLE meal_history (
    id VARCHAR(36) PRIMARY KEY,
    family_id VARCHAR(36) NOT NULL,
    recipe_id VARCHAR(36) NOT NULL,
    cooked_date VARCHAR(10) NOT NULL,
    meal_slot VARCHAR(20) NOT NULL,
    servings_cooked INT NOT NULL DEFAULT 1,
    rating INT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_history_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE,
    CONSTRAINT fk_history_recipe FOREIGN KEY (recipe_id) REFERENCES recipes(id) ON DELETE CASCADE
);

CREATE TABLE shopping_items (
    id VARCHAR(36) PRIMARY KEY,
    weekly_plan_id VARCHAR(36) NOT NULL,
    name VARCHAR(160) NOT NULL,
    quantity DOUBLE NOT NULL,
    unit VARCHAR(30) NOT NULL,
    category VARCHAR(40) NOT NULL DEFAULT 'pantry',
    estimated_cost_minor INT NOT NULL DEFAULT 0,
    is_checked BOOLEAN NOT NULL DEFAULT FALSE,
    is_custom BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_shopping_plan FOREIGN KEY (weekly_plan_id) REFERENCES weekly_plans(id) ON DELETE CASCADE
);

CREATE TABLE budgets (
    id VARCHAR(36) PRIMARY KEY,
    family_id VARCHAR(36) NOT NULL,
    period_type VARCHAR(20) NOT NULL,
    period_start VARCHAR(10) NOT NULL,
    limit_minor INT NOT NULL,
    currency_code VARCHAR(10) NOT NULL DEFAULT 'INR',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_budget_period UNIQUE (family_id, period_type, period_start),
    CONSTRAINT fk_budgets_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE
);

CREATE TABLE expenses (
    id VARCHAR(36) PRIMARY KEY,
    family_id VARCHAR(36) NOT NULL,
    amount_minor INT NOT NULL,
    category VARCHAR(40) NOT NULL,
    purchase_date VARCHAR(10) NOT NULL,
    description VARCHAR(240) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_expenses_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE
);

CREATE TABLE festivals (
    id VARCHAR(36) PRIMARY KEY,
    family_id VARCHAR(36) NOT NULL,
    name_en VARCHAR(140) NOT NULL,
    name_ta VARCHAR(140),
    event_date VARCHAR(10) NOT NULL,
    preferred_cuisine VARCHAR(80),
    notes VARCHAR(400),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_festivals_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE
);

CREATE TABLE fasting_days (
    id VARCHAR(36) PRIMARY KEY,
    family_id VARCHAR(36) NOT NULL,
    fast_date VARCHAR(10) NOT NULL,
    rule_type VARCHAR(40) NOT NULL,
    notes VARCHAR(400),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_fasting_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE
);

CREATE TABLE leftovers (
    id VARCHAR(36) PRIMARY KEY,
    family_id VARCHAR(36) NOT NULL,
    dish_name VARCHAR(160) NOT NULL,
    quantity_label VARCHAR(80) NOT NULL,
    prepared_date VARCHAR(10) NOT NULL,
    storage_location VARCHAR(80) NOT NULL,
    use_by_date VARCHAR(10),
    status VARCHAR(20) NOT NULL DEFAULT 'available',
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_leftovers_family FOREIGN KEY (family_id) REFERENCES families(id) ON DELETE CASCADE
);

CREATE TABLE notifications (
    id VARCHAR(36) PRIMARY KEY,
    user_id VARCHAR(36) NOT NULL,
    category VARCHAR(40) NOT NULL,
    title VARCHAR(160) NOT NULL,
    body VARCHAR(500) NOT NULL,
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_notif_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
