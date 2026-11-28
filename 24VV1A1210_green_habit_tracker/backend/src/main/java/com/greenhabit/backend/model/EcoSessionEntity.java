package com.greenhabit.backend.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "eco_sessions", indexes = {
    @Index(name = "idx_sessions_user", columnList = "user_id")
})
public class EcoSessionEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "user_id", nullable = false, length = 64)
    private String userId;

    @Column(name = "activity_name", nullable = false)
    private String activityName;

    @Column(name = "duration_seconds", nullable = false)
    private int durationSeconds;

    @Column(name = "co2_saved", nullable = false)
    private double co2Saved;

    @Column(name = "resource_saved", nullable = false)
    private double resourceSaved;

    @Column(name = "resource_unit", nullable = false, length = 64)
    private String resourceUnit = "";

    @Column(name = "xp_earned", nullable = false)
    private int xpEarned;

    @Column(name = "created_at", updatable = false)
    private LocalDateTime createdAt = LocalDateTime.now();

    public EcoSessionEntity() {}

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public String getUserId() { return userId; }
    public void setUserId(String userId) { this.userId = userId; }

    public String getActivityName() { return activityName; }
    public void setActivityName(String activityName) { this.activityName = activityName; }

    public int getDurationSeconds() { return durationSeconds; }
    public void setDurationSeconds(int durationSeconds) { this.durationSeconds = durationSeconds; }

    public double getCo2Saved() { return co2Saved; }
    public void setCo2Saved(double co2Saved) { this.co2Saved = co2Saved; }

    public double getResourceSaved() { return resourceSaved; }
    public void setResourceSaved(double resourceSaved) { this.resourceSaved = resourceSaved; }

    public String getResourceUnit() { return resourceUnit; }
    public void setResourceUnit(String resourceUnit) { this.resourceUnit = resourceUnit; }

    public int getXpEarned() { return xpEarned; }
    public void setXpEarned(int xpEarned) { this.xpEarned = xpEarned; }

    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
}
