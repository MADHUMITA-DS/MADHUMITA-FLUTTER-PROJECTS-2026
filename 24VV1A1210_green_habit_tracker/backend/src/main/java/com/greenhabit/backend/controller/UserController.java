package com.greenhabit.backend.controller;

import com.greenhabit.backend.dto.ApiResponse;
import com.greenhabit.backend.dto.UserProfileDto;
import com.greenhabit.backend.dto.UserSettingsDto;
import com.greenhabit.backend.service.AuthService;
import com.greenhabit.backend.service.SettingsService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/users")
public class UserController {

    private final AuthService authService;
    private final SettingsService settingsService;

    public UserController(AuthService authService, SettingsService settingsService) {
        this.authService = authService;
        this.settingsService = settingsService;
    }

    @GetMapping("/{userId}/profile")
    public ResponseEntity<UserProfileDto> getProfile(@PathVariable String userId) {
        return authService.getUserProfile(userId)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    @PutMapping("/{userId}/profile")
    public ResponseEntity<UserProfileDto> updateProfile(@PathVariable String userId, @RequestBody UserProfileDto dto) {
        UserProfileDto updated = authService.updateUserProfile(userId, dto);
        return ResponseEntity.ok(updated);
    }

    @PostMapping("/{userId}/xp")
    public ResponseEntity<ApiResponse> addXp(@PathVariable String userId, @RequestBody Map<String, Integer> payload) {
        int xpGain = payload.getOrDefault("xp", 0);
        authService.updateUserXp(userId, xpGain);
        return ResponseEntity.ok(ApiResponse.ok("XP updated"));
    }

    @GetMapping("/{userId}/settings")
    public ResponseEntity<UserSettingsDto> getSettings(@PathVariable String userId) {
        UserSettingsDto settings = settingsService.getSettings(userId);
        return ResponseEntity.ok(settings);
    }

    @PutMapping("/{userId}/settings")
    public ResponseEntity<UserSettingsDto> saveSettings(@PathVariable String userId, @RequestBody UserSettingsDto dto) {
        UserSettingsDto saved = settingsService.saveSettings(userId, dto);
        return ResponseEntity.ok(saved);
    }
}
