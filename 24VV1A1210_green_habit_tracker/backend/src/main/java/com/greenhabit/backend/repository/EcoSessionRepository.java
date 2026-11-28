package com.greenhabit.backend.repository;

import com.greenhabit.backend.model.EcoSessionEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

@Repository
public interface EcoSessionRepository extends JpaRepository<EcoSessionEntity, Long> {
    List<EcoSessionEntity> findByUserIdOrderByCreatedAtDesc(String userId);
    void deleteByUserId(String userId);
}
