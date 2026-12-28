package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "fasting_days")
public class FastingDayEntity {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "family_id", nullable = false, length = 36)
    public String familyId;
    @Column(name = "fast_date", nullable = false, length = 10)
    public String fastDate;
    @Column(name = "rule_type", nullable = false, length = 40)
    public String ruleType;
    @Column(length = 400)
    public String notes;
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
}
