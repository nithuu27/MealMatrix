package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "leftovers")
public class LeftoverEntity {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "family_id", nullable = false, length = 36)
    public String familyId;
    @Column(name = "dish_name", nullable = false, length = 160)
    public String dishName;
    @Column(name = "quantity_label", nullable = false, length = 80)
    public String quantityLabel;
    @Column(name = "prepared_date", nullable = false, length = 10)
    public String preparedDate;
    @Column(name = "storage_location", nullable = false, length = 80)
    public String storageLocation;
    @Column(name = "use_by_date", length = 10)
    public String useByDate;
    @Column(nullable = false, length = 20)
    public String status = "available";
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
    @Column(name = "updated_at", nullable = false)
    public Instant updatedAt = Instant.now();
}
