package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "auth_sessions")
public class AuthSession {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "user_id", nullable = false, length = 36)
    public String userId;
    @Column(name = "token_id", nullable = false, unique = true, length = 64)
    public String tokenId;
    @Column(name = "expires_at", nullable = false)
    public Instant expiresAt;
    @Column(nullable = false)
    public boolean revoked = false;
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
}
