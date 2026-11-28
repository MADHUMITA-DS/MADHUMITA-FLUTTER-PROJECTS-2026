package com.greenhabit.backend.controller;

import com.greenhabit.backend.dto.ApiResponse;
import com.greenhabit.backend.service.AchievementService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/users/{userId}/achievements")
public class AchievementController {

    private final AchievementService achievementService;

    public AchievementController(AchievementService achievementService) {
        this.achievementService = achievementService;
    }

    @GetMapping
    public ResponseEntity<List<String>> getUnlockedAchievements(@PathVariable String userId) {
        List<String> unlocked = achievementService.getUnlockedAchievementIds(userId);
        return ResponseEntity.ok(unlocked);
    }

    @PostMapping("/{achievementId}")
    public ResponseEntity<ApiResponse> unlockAchievement(
            @PathVariable String userId,
            @PathVariable String achievementId) {
        boolean unlocked = achievementService.unlockAchievement(userId, achievementId);
        return ResponseEntity.ok(ApiResponse.ok(unlocked ? "Achievement unlocked" : "Already unlocked"));
    }
}
