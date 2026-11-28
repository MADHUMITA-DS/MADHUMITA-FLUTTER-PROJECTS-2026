package com.greenhabit.backend.repository;

import com.greenhabit.backend.model.HabitEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface HabitRepository extends JpaRepository<HabitEntity, String> {
    List<HabitEntity> findByUserIdOrderByCreatedDateDesc(String userId);
    List<HabitEntity> findByUserIdAndPausedFalse(String userId);
    Optional<HabitEntity> findByIdAndUserId(String id, String userId);
    void deleteByUserId(String userId);
}
