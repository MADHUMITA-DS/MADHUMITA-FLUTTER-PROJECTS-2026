package com.greenhabit.backend.model;

import jakarta.persistence.*;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name = "daily_records",
    uniqueConstraints = {
        @UniqueConstraint(name = "uk_user_record_date", columnNames = {"user_id", "record_date"})
    },
    indexes = {
        @Index(name = "idx_records_user", columnList = "user_id")
    }
)
public class DailyRecordEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "user_id", nullable = false, length = 64)
    private String userId;

    @Column(name = "record_date", nullable = false)
    private LocalDate recordDate;

    @Column(nullable = false)
    private double score = 1.0;

    @Column(name = "co2_saved", nullable = false)
    private double co2Saved = 0.0;

    @Column(name = "created_at", updatable = false)
    private LocalDateTime createdAt = LocalDateTime.now();

    public DailyRecordEntity() {}

    public DailyRecordEntity(String userId, LocalDate recordDate, double score, double co2Saved) {
        this.userId = userId;
        this.recordDate = recordDate;
        this.score = score;
        this.co2Saved = co2Saved;
        this.createdAt = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public String getUserId() { return userId; }
    public void setUserId(String userId) { this.userId = userId; }

    public LocalDate getRecordDate() { return recordDate; }
    public void setRecordDate(LocalDate recordDate) { this.recordDate = recordDate; }

    public double getScore() { return score; }
    public void setScore(double score) { this.score = score; }

    public double getCo2Saved() { return co2Saved; }
    public void setCo2Saved(double co2Saved) { this.co2Saved = co2Saved; }

    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
}
