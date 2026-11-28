package com.greenhabit.backend.repository;

import com.greenhabit.backend.model.DailyQuestEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.Optional;

@Repository
public interface DailyQuestRepository extends JpaRepository<DailyQuestEntity, Long> {
    Optional<DailyQuestEntity> findByUserIdAndQuestDate(String userId, LocalDate questDate);
    void deleteByUserId(String userId);
}
