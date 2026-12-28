package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "recipes")
public class RecipeEntity {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "family_id", nullable = false, length = 36)
    public String familyId;
    @Column(name = "title_en", nullable = false, length = 180)
    public String titleEn;
    @Column(name = "title_ta", length = 180)
    public String titleTa;
    @Column(name = "meal_slot", nullable = false, length = 20)
    public String mealSlot;
    @Column(name = "diet_type", nullable = false, length = 40)
    public String dietType;
    @Column(nullable = false, length = 80)
    public String cuisine = "South Indian";
    @Column(name = "prep_minutes", nullable = false)
    public int prepMinutes = 15;
    @Column(name = "cook_minutes", nullable = false)
    public int cookMinutes = 20;
    @Column(nullable = false)
    public int servings = 4;
    @Column(name = "is_fasting_friendly", nullable = false)
    public boolean fastingFriendly = false;
    @Column(name = "is_festival_special", nullable = false)
    public boolean festivalSpecial = false;
    @Column(name = "estimated_cost_minor", nullable = false)
    public int estimatedCostMinor = 0;
    @Column(nullable = false)
    public int calories = 0;
    @Column(name = "protein_g", nullable = false)
    public double proteinG = 0;
    @Column(name = "carbs_g", nullable = false)
    public double carbsG = 0;
    @Column(name = "fat_g", nullable = false)
    public double fatG = 0;
    @Column(name = "fiber_g", nullable = false)
    public double fiberG = 0;
    @Column(name = "allergen_tags", nullable = false, length = 400)
    public String allergenTags = "";
    @Column(name = "ingredients_json", columnDefinition = "TEXT")
    public String ingredientsJson;
    @Column(name = "steps_json", columnDefinition = "TEXT")
    public String stepsJson;
    @Column(name = "is_favorite", nullable = false)
    public boolean favorite = false;
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
    @Column(name = "updated_at", nullable = false)
    public Instant updatedAt = Instant.now();
}
