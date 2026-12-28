package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "weekly_plans", uniqueConstraints = {
    @UniqueConstraint(name = "uq_family_week", columnNames = {"family_id", "week_start_date"})
})
public class WeeklyPlanEntity {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "family_id", nullable = false, length = 36)
    public String familyId;
    @Column(name = "week_start_date", nullable = false, length = 10)
    public String weekStartDate;
    @Column(nullable = false, length = 160)
    public String title;
    @Column(name = "budget_limit_minor", nullable = false)
    public int budgetLimitMinor = 0;
    @Column(nullable = false, length = 20)
    public String status = "active";
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
    @Column(name = "updated_at", nullable = false)
    public Instant updatedAt = Instant.now();
}
