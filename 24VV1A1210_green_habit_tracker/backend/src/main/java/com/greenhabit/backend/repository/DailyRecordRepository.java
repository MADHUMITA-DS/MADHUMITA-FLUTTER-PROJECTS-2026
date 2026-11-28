package com.greenhabit.backend.repository;

import com.greenhabit.backend.model.DailyRecordEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

@Repository
public interface DailyRecordRepository extends JpaRepository<DailyRecordEntity, Long> {
    List<DailyRecordEntity> findByUserIdOrderByRecordDateDesc(String userId);
    Optional<DailyRecordEntity> findByUserIdAndRecordDate(String userId, LocalDate recordDate);
    void deleteByUserId(String userId);
}
