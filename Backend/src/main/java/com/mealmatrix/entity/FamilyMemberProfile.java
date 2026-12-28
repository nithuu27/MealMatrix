package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "family_member_profiles")
public class FamilyMemberProfile {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "family_id", nullable = false, length = 36)
    public String familyId;
    @Column(name = "user_id", length = 36)
    public String userId;
    @Column(name = "display_name", nullable = false, length = 120)
    public String displayName;
    @Column(nullable = false, length = 60)
    public String relationship = "Member";
    @Column(name = "age_group", nullable = false, length = 40)
    public String ageGroup = "Adult";
    @Column(name = "diet_type", nullable = false, length = 40)
    public String dietType = "Vegetarian";
    @Column(name = "portion_factor", nullable = false)
    public double portionFactor = 1.0;
    @Column(name = "daily_calorie_target", nullable = false)
    public int dailyCalorieTarget = 2000;
    @Column(name = "preferences_csv", length = 500)
    public String preferencesCsv;
    @Column(name = "dislikes_csv", length = 500)
    public String dislikesCsv;
    @Column(name = "allergies_csv", length = 500)
    public String allergiesCsv;
    @Column(length = 500)
    public String notes;
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
    @Column(name = "updated_at", nullable = false)
    public Instant updatedAt = Instant.now();
}
