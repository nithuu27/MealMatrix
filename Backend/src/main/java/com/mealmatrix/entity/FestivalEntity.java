package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "festivals")
public class FestivalEntity {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "family_id", nullable = false, length = 36)
    public String familyId;
    @Column(name = "name_en", nullable = false, length = 140)
    public String nameEn;
    @Column(name = "name_ta", length = 140)
    public String nameTa;
    @Column(name = "event_date", nullable = false, length = 10)
    public String eventDate;
    @Column(name = "preferred_cuisine", length = 80)
    public String preferredCuisine;
    @Column(length = 400)
    public String notes;
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
}
