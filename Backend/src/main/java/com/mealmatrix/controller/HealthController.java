package com.mealmatrix.controller;

import java.sql.Connection;
import java.time.Instant;
import java.util.Map;
import javax.sql.DataSource;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/health")
public class HealthController {
    private final DataSource dataSource;

    public HealthController(DataSource dataSource) {
        this.dataSource = dataSource;
    }

    /** Confirms the Spring Boot API process is alive and reachable. */
    @GetMapping
    public Map<String, Object> apiHealth() {
        return Map.of(
            "status", "UP",
            "service", "mealmatrix-backend",
            "timestamp", Instant.now().toString()
        );
    }

    /** Separately verifies live MySQL/database connectivity so clients can tell
     * an API outage apart from a database failure. */
    @GetMapping("/db")
    public ResponseEntity<Map<String, Object>> databaseHealth() {
        try (Connection conn = dataSource.getConnection()) {
            boolean valid = conn.isValid(3);
            if (!valid) {
                return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).body(Map.of(
                    "status", "DOWN",
                    "database", "unreachable",
                    "timestamp", Instant.now().toString()
                ));
            }
            return ResponseEntity.ok(Map.of(
                "status", "UP",
                "database", conn.getMetaData().getDatabaseProductName(),
                "timestamp", Instant.now().toString()
            ));
        } catch (Exception ex) {
            return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).body(Map.of(
                "status", "DOWN",
                "database", "connection_failed",
                "timestamp", Instant.now().toString()
            ));
        }
    }
}
