package com.greenhabit.backend.service;

import com.greenhabit.backend.dto.UserSettingsDto;
import com.greenhabit.backend.model.UserSettingsEntity;
import com.greenhabit.backend.repository.UserSettingsRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.Optional;

@Service
public class SettingsService {

    private final UserSettingsRepository settingsRepository;

    public SettingsService(UserSettingsRepository settingsRepository) {
        this.settingsRepository = settingsRepository;
    }

    @Transactional(readOnly = true)
    public UserSettingsDto getSettings(String userId) {
        Optional<UserSettingsEntity> opt = settingsRepository.findByUserId(userId);
        if (opt.isEmpty()) {
            return new UserSettingsDto();
        }
        UserSettingsEntity entity = opt.get();
        UserSettingsDto dto = new UserSettingsDto();
        dto.setDarkModeEnabled(entity.isDarkModeEnabled());
        dto.setNotificationsEnabled(entity.isNotificationsEnabled());
        dto.setDailyGoal(entity.getDailyGoal());
        dto.setSoundEnabled(entity.isSoundEnabled());
        dto.setVibrationEnabled(entity.isVibrationEnabled());
        return dto;
    }

    @Transactional
    public UserSettingsDto saveSettings(String userId, UserSettingsDto dto) {
        UserSettingsEntity entity = settingsRepository.findByUserId(userId)
                .orElseGet(() -> new UserSettingsEntity(userId));

        entity.setDarkModeEnabled(dto.isDarkModeEnabled());
        entity.setNotificationsEnabled(dto.isNotificationsEnabled());
        entity.setDailyGoal(dto.getDailyGoal());
        entity.setSoundEnabled(dto.isSoundEnabled());
        entity.setVibrationEnabled(dto.isVibrationEnabled());

        UserSettingsEntity saved = settingsRepository.save(entity);

        UserSettingsDto result = new UserSettingsDto();
        result.setDarkModeEnabled(saved.isDarkModeEnabled());
        result.setNotificationsEnabled(saved.isNotificationsEnabled());
        result.setDailyGoal(saved.getDailyGoal());
        result.setSoundEnabled(saved.isSoundEnabled());
        result.setVibrationEnabled(saved.isVibrationEnabled());
        return result;
    }
}
