package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "user_settings")
public class UserSettingEntity {
    @Id
    @Column(name = "user_id", length = 36)
    public String userId;

    @Column(name = "language_code", nullable = false, length = 10)
    public String languageCode = "en";

    @Column(name = "theme_mode", nullable = false, length = 20)
    public String themeMode = "system";

    @Column(name = "notifications_enabled", nullable = false)
    public boolean notificationsEnabled = true;

    @Column(name = "updated_at", nullable = false)
    public Instant updatedAt = Instant.now();
}
