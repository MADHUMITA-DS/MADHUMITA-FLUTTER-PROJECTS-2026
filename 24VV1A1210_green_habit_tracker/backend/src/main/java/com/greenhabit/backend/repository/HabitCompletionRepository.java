package com.greenhabit.backend.repository;

import com.greenhabit.backend.model.HabitCompletionEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

@Repository
public interface HabitCompletionRepository extends JpaRepository<HabitCompletionEntity, Long> {
    List<HabitCompletionEntity> findByHabitId(String habitId);
    List<HabitCompletionEntity> findByUserId(String userId);
    List<HabitCompletionEntity> findByUserIdAndCompletionDate(String userId, LocalDate completionDate);
    Optional<HabitCompletionEntity> findByHabitIdAndCompletionDate(String habitId, LocalDate completionDate);
    void deleteByHabitIdAndCompletionDate(String habitId, LocalDate completionDate);
    void deleteByHabitId(String habitId);
    void deleteByUserId(String userId);
}
