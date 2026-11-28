package com.greenhabit.backend.service;

import com.greenhabit.backend.model.UserAchievementEntity;
import com.greenhabit.backend.repository.UserAchievementRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;

@Service
public class AchievementService {

    private final UserAchievementRepository achievementRepository;

    public AchievementService(UserAchievementRepository achievementRepository) {
        this.achievementRepository = achievementRepository;
    }

    @Transactional(readOnly = true)
    public List<String> getUnlockedAchievementIds(String userId) {
        return achievementRepository.findByUserId(userId).stream()
                .filter(UserAchievementEntity::isUnlocked)
                .map(UserAchievementEntity::getAchievementId)
                .collect(Collectors.toList());
    }

    @Transactional
    public boolean unlockAchievement(String userId, String achievementId) {
        Optional<UserAchievementEntity> opt = achievementRepository.findByUserIdAndAchievementId(userId, achievementId);
        if (opt.isPresent()) {
            UserAchievementEntity entity = opt.get();
            if (!entity.isUnlocked()) {
                entity.setUnlocked(true);
                entity.setUnlockedDate(LocalDateTime.now());
                achievementRepository.save(entity);
                return true;
            }
            return false;
        } else {
            UserAchievementEntity entity = new UserAchievementEntity(userId, achievementId);
            achievementRepository.save(entity);
            return true;
        }
    }
}
