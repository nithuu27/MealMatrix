package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "family_join_codes")
public class FamilyJoinCode {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "family_id", nullable = false, length = 36)
    public String familyId;
    @Column(nullable = false, unique = true, length = 20)
    public String code;
    @Column(nullable = false)
    public boolean active = true;
    @Column(name = "expires_at", nullable = false)
    public Instant expiresAt;
    @Column(name = "created_by_user_id", nullable = false, length = 36)
    public String createdByUserId;
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
}
