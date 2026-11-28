package com.greenhabit.backend.model;

import jakarta.persistence.*;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name = "daily_quests",
    uniqueConstraints = {
        @UniqueConstraint(name = "uk_user_quest_date", columnNames = {"user_id", "quest_date"})
    },
    indexes = {
        @Index(name = "idx_quests_user_date", columnList = "user_id, quest_date")
    }
)
public class DailyQuestEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "user_id", nullable = false, length = 64)
    private String userId;

    @Column(name = "quest_date", nullable = false)
    private LocalDate questDate;

    @Column(nullable = false)
    private boolean completed = false;

    @Column(name = "created_at", updatable = false)
    private LocalDateTime createdAt = LocalDateTime.now();

    public DailyQuestEntity() {}

    public DailyQuestEntity(String userId, LocalDate questDate, boolean completed) {
        this.userId = userId;
        this.questDate = questDate;
        this.completed = completed;
        this.createdAt = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public String getUserId() { return userId; }
    public void setUserId(String userId) { this.userId = userId; }

    public LocalDate getQuestDate() { return questDate; }
    public void setQuestDate(LocalDate questDate) { this.questDate = questDate; }

    public boolean isCompleted() { return completed; }
    public void setCompleted(boolean completed) { this.completed = completed; }

    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
}
