package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "meals", uniqueConstraints = {
    @UniqueConstraint(name = "uq_plan_day_slot", columnNames = {"weekly_plan_id", "day_index", "meal_slot"})
})
public class PlannedMealEntity {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "weekly_plan_id", nullable = false, length = 36)
    public String weeklyPlanId;
    @Column(name = "day_index", nullable = false)
    public int dayIndex;
    @Column(name = "meal_date", nullable = false, length = 10)
    public String mealDate;
    @Column(name = "meal_slot", nullable = false, length = 20)
    public String mealSlot;
    @Column(name = "recipe_id", nullable = false, length = 36)
    public String recipeId;
    @Column(nullable = false)
    public int servings = 4;
    @Column(name = "day_type", nullable = false, length = 20)
    public String dayType = "regular";
    @Column(name = "is_locked", nullable = false)
    public boolean locked = false;
    @Column(name = "is_completed", nullable = false)
    public boolean completed = false;
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
    @Column(name = "updated_at", nullable = false)
    public Instant updatedAt = Instant.now();
}
