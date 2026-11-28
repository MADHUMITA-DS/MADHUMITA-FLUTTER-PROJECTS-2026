package com.greenhabit.backend.controller;

import com.greenhabit.backend.dto.ApiResponse;
import com.greenhabit.backend.dto.CompleteHabitRequest;
import com.greenhabit.backend.dto.HabitDto;
import com.greenhabit.backend.service.HabitService;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api")
public class HabitController {

    private final HabitService habitService;

    public HabitController(HabitService habitService) {
        this.habitService = habitService;
    }

    @GetMapping("/users/{userId}/habits")
    public ResponseEntity<List<HabitDto>> getHabitsForUser(@PathVariable String userId) {
        List<HabitDto> habits = habitService.getHabitsForUser(userId);
        return ResponseEntity.ok(habits);
    }

    @PostMapping("/users/{userId}/habits")
    public ResponseEntity<HabitDto> createHabit(@PathVariable String userId, @RequestBody HabitDto dto) {
        HabitDto created = habitService.createHabit(userId, dto);
        return ResponseEntity.ok(created);
    }

    @PostMapping("/users/{userId}/habits/seed-defaults")
    public ResponseEntity<ApiResponse> seedDefaults(@PathVariable String userId) {
        habitService.seedDefaultHabits(userId);
        return ResponseEntity.ok(ApiResponse.ok("Default habits seeded"));
    }

    @PutMapping("/habits/{habitId}")
    public ResponseEntity<HabitDto> updateHabit(@PathVariable String habitId, @RequestBody HabitDto dto) {
        return habitService.updateHabit(habitId, dto)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    @DeleteMapping("/habits/{habitId}")
    public ResponseEntity<ApiResponse> deleteHabit(@PathVariable String habitId) {
        boolean deleted = habitService.deleteHabit(habitId);
        if (deleted) {
            return ResponseEntity.ok(ApiResponse.ok("Habit deleted"));
        } else {
            return ResponseEntity.notFound().build();
        }
    }

    @PostMapping("/habits/{habitId}/complete")
    public ResponseEntity<HabitDto> completeHabit(
            @PathVariable String habitId,
            @RequestBody(required = false) CompleteHabitRequest request) {
        String dateStr = request != null ? request.getDate() : null;
        return habitService.completeHabit(habitId, dateStr)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }

    @PostMapping("/habits/{habitId}/undo")
    public ResponseEntity<HabitDto> undoCompletion(
            @PathVariable String habitId,
            @RequestBody(required = false) CompleteHabitRequest request) {
        String dateStr = request != null ? request.getDate() : null;
        return habitService.undoCompletion(habitId, dateStr)
                .map(ResponseEntity::ok)
                .orElse(ResponseEntity.notFound().build());
    }
}
