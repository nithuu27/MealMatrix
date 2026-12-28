package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "family_memberships", uniqueConstraints = {
    @UniqueConstraint(name = "uq_family_user", columnNames = {"family_id", "user_id"})
})
public class FamilyMembership {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "family_id", nullable = false, length = 36)
    public String familyId;
    @Column(name = "user_id", nullable = false, length = 36)
    public String userId;
    @Column(name = "member_role", nullable = false, length = 20)
    public String memberRole = "MEMBER";
    @Column(name = "joined_at", nullable = false)
    public Instant joinedAt = Instant.now();
}
