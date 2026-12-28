package com.mealmatrix.entity;

import jakarta.persistence.*;
import java.time.Instant;

@Entity
@Table(name = "users")
public class UserAccount {
    @Id @Column(length = 36)
    public String id;
    @Column(name = "full_name", nullable = false, length = 120)
    public String fullName;
    @Column(nullable = false, unique = true, length = 190)
    public String email;
    @Column(name = "country_code", nullable = false, length = 10)
    public String countryCode = "+91";
    @Column(name = "mobile_number", nullable = false, unique = true, length = 24)
    public String mobileNumber;
    @Column(name = "password_hash", nullable = false, length = 100)
    public String passwordHash;
    @Column(nullable = false, length = 20)
    public String role = "MEMBER";
    @Column(nullable = false)
    public boolean active = true;
    @Column(name = "created_at", nullable = false)
    public Instant createdAt = Instant.now();
    @Column(name = "updated_at", nullable = false)
    public Instant updatedAt = Instant.now();
}
