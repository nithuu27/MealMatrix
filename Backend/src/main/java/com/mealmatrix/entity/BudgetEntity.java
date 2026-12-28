package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "budgets", uniqueConstraints = {
    @UniqueConstraint(name = "uq_budget_period", columnNames = {"family_id", "period_type", "period_start"})
})
public class BudgetEntity {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "family_id", nullable = false, length = 36)
    public String familyId;
    @Column(name = "period_type", nullable = false, length = 20)
    public String periodType;
    @Column(name = "period_start", nullable = false, length = 10)
    public String periodStart;
    @Column(name = "limit_minor", nullable = false)
    public int limitMinor;
    @Column(name = "currency_code", nullable = false, length = 10)
    public String currencyCode = "INR";
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
    @Column(name = "updated_at", nullable = false)
    public Instant updatedAt = Instant.now();
}
