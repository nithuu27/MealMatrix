package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "shopping_items")
public class ShoppingItemEntity {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "weekly_plan_id", nullable = false, length = 36)
    public String weeklyPlanId;
    @Column(nullable = false, length = 160)
    public String name;
    @Column(nullable = false)
    public double quantity;
    @Column(nullable = false, length = 30)
    public String unit;
    @Column(nullable = false, length = 40)
    public String category = "pantry";
    @Column(name = "estimated_cost_minor", nullable = false)
    public int estimatedCostMinor = 0;
    @Column(name = "is_checked", nullable = false)
    public boolean checked = false;
    @Column(name = "is_custom", nullable = false)
    public boolean custom = false;
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
    @Column(name = "updated_at", nullable = false)
    public Instant updatedAt = Instant.now();
}
