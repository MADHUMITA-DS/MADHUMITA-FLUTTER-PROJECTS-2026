package com.greenhabit.backend.model;

import jakarta.persistence.*;
import java.time.LocalDateTime;

@Entity
@Table(name = "user_achievements",
    uniqueConstraints = {
        @UniqueConstraint(name = "uk_user_achievement", columnNames = {"user_id", "achievement_id"})
    },
    indexes = {
        @Index(name = "idx_achievements_user", columnList = "user_id")
    }
)
public class UserAchievementEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "user_id", nullable = false, length = 64)
    private String userId;

    @Column(name = "achievement_id", nullable = false, length = 64)
    private String achievementId;

    @Column(nullable = false)
    private boolean unlocked = true;

    @Column(name = "unlocked_date")
    private LocalDateTime unlockedDate = LocalDateTime.now();

    public UserAchievementEntity() {}

    public UserAchievementEntity(String userId, String achievementId) {
        this.userId = userId;
        this.achievementId = achievementId;
        this.unlocked = true;
        this.unlockedDate = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public String getUserId() { return userId; }
    public void setUserId(String userId) { this.userId = userId; }

    public String getAchievementId() { return achievementId; }
    public void setAchievementId(String achievementId) { this.achievementId = achievementId; }

    public boolean isUnlocked() { return unlocked; }
    public void setUnlocked(boolean unlocked) { this.unlocked = unlocked; }

    public LocalDateTime getUnlockedDate() { return unlockedDate; }
    public void setUnlockedDate(LocalDateTime unlockedDate) { this.unlockedDate = unlockedDate; }
}
