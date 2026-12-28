package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "expenses")
public class ExpenseEntity {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "family_id", nullable = false, length = 36)
    public String familyId;
    @Column(name = "amount_minor", nullable = false)
    public int amountMinor;
    @Column(nullable = false, length = 40)
    public String category;
    @Column(name = "purchase_date", nullable = false, length = 10)
    public String purchaseDate;
    @Column(nullable = false, length = 240)
    public String description;
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
}
