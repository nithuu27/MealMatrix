package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "families")
public class FamilyEntity {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "owner_user_id", nullable = false, length = 36)
    public String ownerUserId;
    @Column(nullable = false, length = 140)
    public String name;
    @Column(length = 500)
    public String description;
    @Column(name = "expected_members", nullable = false)
    public int expectedMembers = 4;
    @Column(length = 120)
    public String region;
    @Column(name = "currency_code", nullable = false, length = 10)
    public String currencyCode = "INR";
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
    @Column(name = "updated_at", nullable = false)
    public Instant updatedAt = Instant.now();
}
