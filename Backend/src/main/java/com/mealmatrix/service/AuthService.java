package com.mealmatrix.service;

import com.mealmatrix.entity.AuthSession;
import com.mealmatrix.entity.UserAccount;
import com.mealmatrix.exception.ApiException;
import com.mealmatrix.repository.AuthSessionRepository;
import com.mealmatrix.repository.UserAccountRepository;
import com.mealmatrix.security.JwtService;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Map;
import java.util.UUID;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AuthService {
    private final UserAccountRepository userRepo;
    private final AuthSessionRepository sessionRepo;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final boolean allowInitialAdmin;
    private final long expHours;
    private final long rememberDays;

    public AuthService(
        UserAccountRepository userRepo,
        AuthSessionRepository sessionRepo,
        PasswordEncoder passwordEncoder,
        JwtService jwtService,
        @Value("${mealmatrix.auth.allow-initial-admin-registration:false}") boolean allowInitialAdmin,
        @Value("${mealmatrix.jwt.expiration-hours:24}") long expHours,
        @Value("${mealmatrix.jwt.remember-me-days:30}") long rememberDays
    ) {
        this.userRepo = userRepo;
        this.sessionRepo = sessionRepo;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.allowInitialAdmin = allowInitialAdmin;
        this.expHours = expHours;
        this.rememberDays = rememberDays;
    }

    @Transactional
    public Map<String, Object> registerAdmin(
        String fullName,
        String email,
        String countryCode,
        String mobileNumber,
        String password
    ) {
        if (!allowInitialAdmin) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Initial administrator registration is disabled.");
        }
        if (userRepo.existsByRole("ADMIN")) {
            throw new ApiException(HttpStatus.CONFLICT, "An administrator account already exists.");
        }
        return createUser(fullName, email, countryCode, mobileNumber, password, "ADMIN", false);
    }

    @Transactional
    public Map<String, Object> registerMember(
        String fullName,
        String email,
        String countryCode,
        String mobileNumber,
        String password
    ) {
        return createUser(fullName, email, countryCode, mobileNumber, password, "MEMBER", false);
    }

    private Map<String, Object> createUser(
        String fullName,
        String email,
        String countryCode,
        String mobileNumber,
        String password,
        String role,
        boolean rememberMe
    ) {
        String normalizedEmail = email.trim().toLowerCase();
        String normalizedMobile = mobileNumber.replaceAll("[\\s\\-()]", "").trim();
        validatePasswordStrength(password);

        if (userRepo.existsByEmailIgnoreCase(normalizedEmail)) {
            throw new ApiException(HttpStatus.CONFLICT, "An account with this email already exists.");
        }
        if (userRepo.existsByMobileNumber(normalizedMobile)) {
            throw new ApiException(HttpStatus.CONFLICT, "An account with this mobile number already exists.");
        }

        UserAccount user = new UserAccount();
        user.id = UUID.randomUUID().toString();
        user.fullName = fullName.trim();
        user.email = normalizedEmail;
        user.countryCode = (countryCode == null || countryCode.isBlank()) ? "+91" : countryCode.trim();
        user.mobileNumber = normalizedMobile;
        user.passwordHash = passwordEncoder.encode(password);
        user.role = role;
        user.createdAt = Instant.now();
        user.updatedAt = user.createdAt;
        userRepo.save(user);

        return issueSessionResponse(user, rememberMe);
    }

    @Transactional
    public Map<String, Object> login(String identifier, String password, boolean rememberMe) {
        String trimmed = identifier.trim();
        UserAccount user = trimmed.contains("@")
            ? userRepo.findByEmailIgnoreCase(trimmed.toLowerCase()).orElse(null)
            : userRepo.findByMobileNumber(trimmed.replaceAll("[\\s\\-()]", "")).orElse(null);

        if (user == null || !user.active || !passwordEncoder.matches(password, user.passwordHash)) {
            // Generic error avoids revealing whether an account exists.
            throw new ApiException(HttpStatus.UNAUTHORIZED, "Invalid email/mobile number or password.");
        }
        return issueSessionResponse(user, rememberMe);
    }

    @Transactional
    public void logout(String tokenId) {
        if (tokenId == null) return;
        sessionRepo.findByTokenId(tokenId).ifPresent(session -> {
            session.revoked = true;
            sessionRepo.save(session);
        });
    }

    @Transactional
    public void changePassword(String userId, String currentPassword, String newPassword) {
        UserAccount user = userRepo.findById(userId)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Account not found."));
        if (!passwordEncoder.matches(currentPassword, user.passwordHash)) {
            throw new ApiException(HttpStatus.UNAUTHORIZED, "Current password is incorrect.");
        }
        validatePasswordStrength(newPassword);
        user.passwordHash = passwordEncoder.encode(newPassword);
        user.updatedAt = Instant.now();
        userRepo.save(user);
    }

    public Map<String, Object> getProfile(String userId) {
        UserAccount user = userRepo.findById(userId)
            .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Account not found."));
        return safeUserDto(user);
    }

    private Map<String, Object> issueSessionResponse(UserAccount user, boolean rememberMe) {
        Instant expiresAt = rememberMe
            ? Instant.now().plus(rememberDays, ChronoUnit.DAYS)
            : Instant.now().plus(expHours, ChronoUnit.HOURS);
        String tokenId = UUID.randomUUID().toString().replace("-", "");

        AuthSession session = new AuthSession();
        session.id = UUID.randomUUID().toString();
        session.userId = user.id;
        session.tokenId = tokenId;
        session.expiresAt = expiresAt;
        sessionRepo.save(session);

        String jwt = jwtService.createToken(user.id, user.role, tokenId, expiresAt);
        return Map.of(
            "token", jwt,
            "expiresAt", expiresAt.toString(),
            "user", safeUserDto(user)
        );
    }

    private Map<String, Object> safeUserDto(UserAccount user) {
        return Map.of(
            "id", user.id,
            "fullName", user.fullName,
            "email", user.email,
            "countryCode", user.countryCode,
            "mobileNumber", user.mobileNumber,
            "role", user.role
        );
    }

    private void validatePasswordStrength(String password) {
        if (password == null || password.length() < 8
            || !password.matches(".*[A-Z].*")
            || !password.matches(".*[a-z].*")
            || !password.matches(".*[0-9].*")
            || !password.matches(".*[^A-Za-z0-9\\s].*")) {
            throw new ApiException(
                HttpStatus.BAD_REQUEST,
                "Password must be 8+ characters and include upper, lower, digit, and symbol."
            );
        }
    }
}
