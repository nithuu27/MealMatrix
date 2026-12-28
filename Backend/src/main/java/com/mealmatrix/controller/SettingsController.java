package com.mealmatrix.controller;

import com.mealmatrix.entity.UserSettingEntity;
import com.mealmatrix.repository.UserSettingRepository;
import java.time.Instant;
import java.util.Set;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/settings")
public class SettingsController {
    private static final Set<String> VALID_LANGS = Set.of("en", "ta");
    private static final Set<String> VALID_THEMES = Set.of("system", "light", "dark");

    private final UserSettingRepository settingsRepo;

    public SettingsController(UserSettingRepository settingsRepo) {
        this.settingsRepo = settingsRepo;
    }

    public record UpdateSettingsRequest(
        String languageCode,
        String themeMode,
        Boolean notificationsEnabled
    ) {}

    @GetMapping
    public UserSettingEntity getMySettings(Authentication auth) {
        String userId = auth.getName();
        return settingsRepo.findById(userId).orElseGet(() -> {
            UserSettingEntity defaults = new UserSettingEntity();
            defaults.userId = userId;
            return defaults;
        });
    }

    @PutMapping
    public UserSettingEntity updateMySettings(
        Authentication auth,
        @RequestBody UpdateSettingsRequest req
    ) {
        String userId = auth.getName();
        UserSettingEntity s = settingsRepo.findById(userId).orElseGet(() -> {
            UserSettingEntity created = new UserSettingEntity();
            created.userId = userId;
            return created;
        });
        if (req.languageCode() != null && VALID_LANGS.contains(req.languageCode().toLowerCase())) {
            s.languageCode = req.languageCode().toLowerCase();
        }
        if (req.themeMode() != null && VALID_THEMES.contains(req.themeMode().toLowerCase())) {
            s.themeMode = req.themeMode().toLowerCase();
        }
        if (req.notificationsEnabled() != null) {
            s.notificationsEnabled = req.notificationsEnabled();
        }
        s.updatedAt = Instant.now();
        return settingsRepo.save(s);
    }
}
