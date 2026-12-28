package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "notifications")
public class NotificationEntity {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "user_id", nullable = false, length = 36)
    public String userId;
    @Column(nullable = false, length = 40)
    public String category;
    @Column(nullable = false, length = 160)
    public String title;
    @Column(nullable = false, length = 500)
    public String body;
    @Column(name = "is_read", nullable = false)
    public boolean read = false;
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
}
