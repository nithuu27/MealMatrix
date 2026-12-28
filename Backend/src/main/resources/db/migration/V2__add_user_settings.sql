-- MealMatrix MySQL 8 Schema (Flyway V2)
-- Adds persistent per-user settings (language, theme, notifications).

CREATE TABLE user_settings (
    user_id VARCHAR(36) PRIMARY KEY,
    language_code VARCHAR(10) NOT NULL DEFAULT 'en',
    theme_mode VARCHAR(20) NOT NULL DEFAULT 'system',
    notifications_enabled BOOLEAN NOT NULL DEFAULT TRUE,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_user_settings_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
