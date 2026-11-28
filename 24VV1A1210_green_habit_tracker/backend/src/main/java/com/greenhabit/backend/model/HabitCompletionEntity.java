package com.greenhabit.backend.model;

import jakarta.persistence.*;
import java.time.LocalDate;
import java.time.LocalDateTime;

@Entity
@Table(name = "habit_completions",
    uniqueConstraints = {
        @UniqueConstraint(name = "uk_habit_date", columnNames = {"habit_id", "completion_date"})
    },
    indexes = {
        @Index(name = "idx_completions_user_date", columnList = "user_id, completion_date")
    }
)
public class HabitCompletionEntity {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "habit_id", nullable = false, length = 64)
    private String habitId;

    @Column(name = "user_id", nullable = false, length = 64)
    private String userId;

    @Column(name = "completion_date", nullable = false)
    private LocalDate completionDate;

    @Column(name = "created_at", updatable = false)
    private LocalDateTime createdAt = LocalDateTime.now();

    public HabitCompletionEntity() {}

    public HabitCompletionEntity(String habitId, String userId, LocalDate completionDate) {
        this.habitId = habitId;
        this.userId = userId;
        this.completionDate = completionDate;
        this.createdAt = LocalDateTime.now();
    }

    public Long getId() { return id; }
    public void setId(Long id) { this.id = id; }

    public String getHabitId() { return habitId; }
    public void setHabitId(String habitId) { this.habitId = habitId; }

    public String getUserId() { return userId; }
    public void setUserId(String userId) { this.userId = userId; }

    public LocalDate getCompletionDate() { return completionDate; }
    public void setCompletionDate(LocalDate completionDate) { this.completionDate = completionDate; }

    public LocalDateTime getCreatedAt() { return createdAt; }
    public void setCreatedAt(LocalDateTime createdAt) { this.createdAt = createdAt; }
}
