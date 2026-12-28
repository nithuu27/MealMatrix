package com.mealmatrix.controller;

import com.mealmatrix.service.AuthService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/auth")
public class AuthController {
    private final AuthService authService;

    public AuthController(AuthService authService) {
        this.authService = authService;
    }

    public record RegisterRequest(
        @NotBlank String fullName,
        @NotBlank @Email String email,
        String countryCode,
        @NotBlank String mobileNumber,
        @NotBlank String password
    ) {}

    public record LoginRequest(
        @NotBlank String identifier,
        @NotBlank String password,
        boolean rememberMe
    ) {}

    public record ChangePasswordRequest(
        @NotBlank String currentPassword,
        @NotBlank String newPassword
    ) {}

    @PostMapping("/register-admin")
    public ResponseEntity<Map<String, Object>> registerAdmin(@Valid @RequestBody RegisterRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(
            authService.registerAdmin(req.fullName(), req.email(), req.countryCode(), req.mobileNumber(), req.password())
        );
    }

    @PostMapping("/register")
    public ResponseEntity<Map<String, Object>> registerMember(@Valid @RequestBody RegisterRequest req) {
        return ResponseEntity.status(HttpStatus.CREATED).body(
            authService.registerMember(req.fullName(), req.email(), req.countryCode(), req.mobileNumber(), req.password())
        );
    }

    @PostMapping("/login")
    public Map<String, Object> login(@Valid @RequestBody LoginRequest req) {
        return authService.login(req.identifier(), req.password(), req.rememberMe());
    }

    @PostMapping("/logout")
    public Map<String, Object> logout(Authentication auth) {
        if (auth != null && auth.getCredentials() instanceof String tokenId) {
            authService.logout(tokenId);
        }
        return Map.of("status", "logged_out");
    }

    @GetMapping("/me")
    public Map<String, Object> me(Authentication auth) {
        return authService.getProfile(auth.getName());
    }

    @PostMapping("/change-password")
    public Map<String, Object> changePassword(Authentication auth, @Valid @RequestBody ChangePasswordRequest req) {
        authService.changePassword(auth.getName(), req.currentPassword(), req.newPassword());
        return Map.of("status", "password_updated");
    }

    @GetMapping("/forgot-password-info")
    public Map<String, Object> forgotPasswordInfo() {
        return Map.of(
            "emailProviderConfigured", false,
            "smsOtpConfigured", false,
            "message", "No SMTP/email or SMS OTP provider is configured yet. "
                + "No fake OTP or email will be sent. Configure SMTP credentials "
                + "in production environment variables to enable remote password reset."
        );
    }
}
