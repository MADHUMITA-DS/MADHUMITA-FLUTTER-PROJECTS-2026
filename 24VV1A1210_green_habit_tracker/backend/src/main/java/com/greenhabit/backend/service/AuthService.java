package com.greenhabit.backend.service;

import com.greenhabit.backend.dto.AuthRequest;
import com.greenhabit.backend.dto.AuthResponse;
import com.greenhabit.backend.dto.UserProfileDto;
import com.greenhabit.backend.model.UserAchievementEntity;
import com.greenhabit.backend.model.UserEntity;
import com.greenhabit.backend.model.UserSettingsEntity;
import com.greenhabit.backend.repository.UserAchievementRepository;
import com.greenhabit.backend.repository.UserRepository;
import com.greenhabit.backend.repository.UserSettingsRepository;
import com.greenhabit.backend.util.PasswordUtil;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
public class AuthService {

    private final UserRepository userRepository;
    private final UserSettingsRepository settingsRepository;
    private final UserAchievementRepository achievementRepository;

    public AuthService(UserRepository userRepository,
                       UserSettingsRepository settingsRepository,
                       UserAchievementRepository achievementRepository) {
        this.userRepository = userRepository;
        this.settingsRepository = settingsRepository;
        this.achievementRepository = achievementRepository;
    }

    @Transactional
    public AuthResponse register(AuthRequest request) {
        if (request.getEmail() == null || !request.getEmail().contains("@")) {
            return AuthResponse.failure("Please enter a valid email address", false);
        }
        if (request.getPassword() == null || request.getPassword().length() < 6) {
            return AuthResponse.failure("Password must be at least 6 characters", false);
        }
        if (request.getName() == null || request.getName().trim().isEmpty()) {
            return AuthResponse.failure("Please enter your name or alias", false);
        }

        String cleanEmail = request.getEmail().trim().toLowerCase();
        if (userRepository.existsByEmailIgnoreCase(cleanEmail)) {
            return AuthResponse.failure("Account already exists! Switched to Sign In for you.", true);
        }

        String userId = UUID.randomUUID().toString();
        String hashedPassword = PasswordUtil.hashPassword(request.getPassword().trim());
        String avatar = (request.getAvatarEmoji() != null && !request.getAvatarEmoji().isEmpty()) ? request.getAvatarEmoji() : "🌱";

        UserEntity user = new UserEntity(userId, cleanEmail, request.getName().trim(), hashedPassword, avatar);
        userRepository.save(user);

        UserSettingsEntity settings = new UserSettingsEntity(userId);
        settingsRepository.save(settings);

        UserProfileDto profile = buildProfileDto(user);
        return AuthResponse.ok("Welcome, " + user.getName() + "! Account created.", profile);
    }

    @Transactional(readOnly = true)
    public AuthResponse login(AuthRequest request) {
        String cleanEmail = request.getEmail() != null ? request.getEmail().trim().toLowerCase() : "";
        String cleanPassword = request.getPassword() != null ? request.getPassword().trim() : "";

        // Demo user support
        if ("demo@greenhabit.app".equals(cleanEmail) || ("demo".equals(cleanEmail) && "demo".equals(cleanPassword))) {
            return handleDemoLogin();
        }

        Optional<UserEntity> userOpt = userRepository.findByEmailIgnoreCase(cleanEmail);
        if (userOpt.isEmpty()) {
            return AuthResponse.failure("No account found with this email. Please switch to Create Account.", false);
        }

        UserEntity user = userOpt.get();
        if (!PasswordUtil.verifyPassword(cleanPassword, user.getPasswordHash())) {
            return AuthResponse.failure("Incorrect password. Please try again.", false);
        }

        UserProfileDto profile = buildProfileDto(user);
        return AuthResponse.ok("Welcome back, " + user.getName() + "!", profile);
    }

    @Transactional
    public AuthResponse handleDemoLogin() {
        final String demoEmail = "demo@greenhabit.app";
        Optional<UserEntity> existing = userRepository.findByEmailIgnoreCase(demoEmail);
        UserEntity demoUser;
        if (existing.isPresent()) {
            demoUser = existing.get();
        } else {
            demoUser = new UserEntity(
                    UUID.randomUUID().toString(),
                    demoEmail,
                    "Eco Ambassador",
                    PasswordUtil.hashPassword("demo"),
                    "🌱"
            );
            demoUser.setXp(120);
            userRepository.save(demoUser);

            UserSettingsEntity settings = new UserSettingsEntity(demoUser.getId());
            settingsRepository.save(settings);
        }

        UserProfileDto profile = buildProfileDto(demoUser);
        return AuthResponse.ok("Signed in as Demo User!", profile);
    }

    @Transactional(readOnly = true)
    public Optional<UserProfileDto> getUserProfile(String userIdOrEmail) {
        Optional<UserEntity> userOpt = userRepository.findById(userIdOrEmail);
        if (userOpt.isEmpty()) {
            userOpt = userRepository.findByEmailIgnoreCase(userIdOrEmail);
        }
        return userOpt.map(this::buildProfileDto);
    }

    @Transactional
    public UserProfileDto updateUserProfile(String userIdOrEmail, UserProfileDto dto) {
        Optional<UserEntity> userOpt = userRepository.findById(userIdOrEmail);
        if (userOpt.isEmpty()) {
            userOpt = userRepository.findByEmailIgnoreCase(userIdOrEmail);
        }
        if (userOpt.isEmpty()) {
            throw new RuntimeException("User not found: " + userIdOrEmail);
        }
        UserEntity user = userOpt.get();
        if (dto.getName() != null && !dto.getName().trim().isEmpty()) {
            user.setName(dto.getName().trim());
        }
        if (dto.getAvatarEmoji() != null && !dto.getAvatarEmoji().isEmpty()) {
            user.setAvatarEmoji(dto.getAvatarEmoji());
        }
        if (dto.getXp() >= 0) {
            user.setXp(dto.getXp());
        }
        userRepository.save(user);
        return buildProfileDto(user);
    }

    @Transactional
    public void updateUserXp(String userIdOrEmail, int xpGain) {
        Optional<UserEntity> userOpt = userRepository.findById(userIdOrEmail);
        if (userOpt.isEmpty()) {
            userOpt = userRepository.findByEmailIgnoreCase(userIdOrEmail);
        }
        if (userOpt.isPresent()) {
            UserEntity user = userOpt.get();
            user.setXp(Math.max(0, user.getXp() + xpGain));
            userRepository.save(user);
        }
    }

    public UserProfileDto buildProfileDto(UserEntity user) {
        UserProfileDto dto = new UserProfileDto(
                user.getId(),
                user.getName(),
                user.getEmail(),
                user.getAvatarEmoji(),
                user.getXp()
        );
        List<String> unlocked = achievementRepository.findByUserId(user.getId()).stream()
                .filter(UserAchievementEntity::isUnlocked)
                .map(UserAchievementEntity::getAchievementId)
                .collect(Collectors.toList());
        dto.setUnlockedAchievements(unlocked);
        return dto;
    }
}
