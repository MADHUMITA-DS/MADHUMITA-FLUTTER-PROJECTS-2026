package com.greenhabit.backend.controller;

import com.greenhabit.backend.dto.ApiResponse;
import com.greenhabit.backend.dto.DailyRecordDto;
import com.greenhabit.backend.dto.EcoSessionDto;
import com.greenhabit.backend.service.AnalyticsService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/users/{userId}")
public class AnalyticsController {

    private final AnalyticsService analyticsService;

    public AnalyticsController(AnalyticsService analyticsService) {
        this.analyticsService = analyticsService;
    }

    // Eco Sessions
    @GetMapping("/eco-sessions")
    public ResponseEntity<List<EcoSessionDto>> getEcoSessions(@PathVariable String userId) {
        return ResponseEntity.ok(analyticsService.getEcoSessions(userId));
    }

    @PostMapping("/eco-sessions")
    public ResponseEntity<EcoSessionDto> saveEcoSession(
            @PathVariable String userId,
            @RequestBody EcoSessionDto dto) {
        return ResponseEntity.ok(analyticsService.saveEcoSession(userId, dto));
    }

    // Daily Records
    @GetMapping("/daily-records")
    public ResponseEntity<List<DailyRecordDto>> getDailyRecords(@PathVariable String userId) {
        return ResponseEntity.ok(analyticsService.getDailyRecords(userId));
    }

    @PostMapping("/daily-records")
    public ResponseEntity<DailyRecordDto> saveDailyRecord(
            @PathVariable String userId,
            @RequestBody DailyRecordDto dto) {
        return ResponseEntity.ok(analyticsService.saveDailyRecord(userId, dto));
    }

    // Daily Quest
    @GetMapping("/daily-quest")
    public ResponseEntity<Map<String, Boolean>> isQuestCompletedToday(@PathVariable String userId) {
        boolean completed = analyticsService.isQuestCompletedToday(userId);
        return ResponseEntity.ok(Map.of("completed", completed));
    }

    @PostMapping("/daily-quest/complete")
    public ResponseEntity<ApiResponse> markQuestCompletedToday(@PathVariable String userId) {
        analyticsService.markQuestCompletedToday(userId);
        return ResponseEntity.ok(ApiResponse.ok("Quest completed today"));
    }
}
