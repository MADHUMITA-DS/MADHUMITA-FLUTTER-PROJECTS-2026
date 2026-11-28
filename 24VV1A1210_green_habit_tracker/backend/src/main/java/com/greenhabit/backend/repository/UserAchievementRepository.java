package com.greenhabit.backend.repository;

import com.greenhabit.backend.model.UserAchievementEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface UserAchievementRepository extends JpaRepository<UserAchievementEntity, Long> {
    List<UserAchievementEntity> findByUserId(String userId);
    Optional<UserAchievementEntity> findByUserIdAndAchievementId(String userId, String achievementId);
    void deleteByUserId(String userId);
}
