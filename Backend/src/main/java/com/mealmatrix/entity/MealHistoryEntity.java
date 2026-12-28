package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "meal_history")
public class MealHistoryEntity {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "family_id", nullable = false, length = 36)
    public String familyId;
    @Column(name = "recipe_id", nullable = false, length = 36)
    public String recipeId;
    @Column(name = "cooked_date", nullable = false, length = 10)
    public String cookedDate;
    @Column(name = "meal_slot", nullable = false, length = 20)
    public String mealSlot;
    @Column(name = "servings_cooked", nullable = false)
    public int servingsCooked = 1;
    public Integer rating;
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
}
