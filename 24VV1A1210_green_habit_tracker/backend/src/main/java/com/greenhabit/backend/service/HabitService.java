package com.greenhabit.backend.service;

import com.greenhabit.backend.dto.HabitDto;
import com.greenhabit.backend.model.HabitCompletionEntity;
import com.greenhabit.backend.model.HabitEntity;
import com.greenhabit.backend.repository.HabitCompletionRepository;
import com.greenhabit.backend.repository.HabitRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.*;
import java.util.stream.Collectors;

@Service
public class HabitService {

    private static final DateTimeFormatter DATE_FORMATTER = DateTimeFormatter.ofPattern("yyyy-MM-dd");

    private final HabitRepository habitRepository;
    private final HabitCompletionRepository completionRepository;

    public HabitService(HabitRepository habitRepository, HabitCompletionRepository completionRepository) {
        this.habitRepository = habitRepository;
        this.completionRepository = completionRepository;
    }

    @Transactional(readOnly = true)
    public List<HabitDto> getHabitsForUser(String userId) {
        List<HabitEntity> entities = habitRepository.findByUserIdOrderByCreatedDateDesc(userId);
        return entities.stream().map(this::toDto).collect(Collectors.toList());
    }

    @Transactional
    public HabitDto createHabit(String userId, HabitDto dto) {
        HabitEntity entity = new HabitEntity();
        entity.setId(dto.getId() != null && !dto.getId().isEmpty() ? dto.getId() : UUID.randomUUID().toString());
        entity.setUserId(userId);
        entity.setName(dto.getName());
        entity.setDescription(dto.getDescription() != null ? dto.getDescription() : "");
        entity.setCategory(dto.getCategory() != null ? dto.getCategory() : "lifestyle");
        entity.setIcon(dto.getIcon() != null ? dto.getIcon() : "eco_outlined");
        entity.setFrequency(dto.getFrequency() != null ? dto.getFrequency() : "Daily");
        entity.setCustomDays(dto.getCustomDays() != null ? dto.getCustomDays().stream().map(String::valueOf).collect(Collectors.joining(",")) : "");
        entity.setReminderHour(dto.getReminderHour());
        entity.setReminderMinute(dto.getReminderMinute());
        entity.setCreatedDate(parseDateTime(dto.getCreatedDate(), LocalDateTime.now()));
        if (dto.getStartDate() != null) {
            entity.setStartDate(parseDateTime(dto.getStartDate(), null));
        }
        entity.setPaused(dto.isPaused());
        entity.setEnvironmentalImpactValue(dto.getEnvironmentalImpactValue() > 0 ? dto.getEnvironmentalImpactValue() : 1.0);
        entity.setCurrentStreak(dto.getCurrentStreak());
        entity.setLongestStreak(dto.getLongestStreak());

        HabitEntity saved = habitRepository.save(entity);

        // Save any initial completion dates
        if (dto.getCompletionDates() != null) {
            for (String dStr : dto.getCompletionDates()) {
                try {
                    LocalDate d = LocalDate.parse(dStr, DATE_FORMATTER);
                    if (completionRepository.findByHabitIdAndCompletionDate(saved.getId(), d).isEmpty()) {
                        completionRepository.save(new HabitCompletionEntity(saved.getId(), userId, d));
                    }
                } catch (Exception ignored) {}
            }
        }

        return toDto(saved);
    }

    @Transactional
    public Optional<HabitDto> updateHabit(String habitId, HabitDto dto) {
        Optional<HabitEntity> opt = habitRepository.findById(habitId);
        if (opt.isEmpty()) return Optional.empty();

        HabitEntity entity = opt.get();
        if (dto.getName() != null) entity.setName(dto.getName());
        if (dto.getDescription() != null) entity.setDescription(dto.getDescription());
        if (dto.getCategory() != null) entity.setCategory(dto.getCategory());
        if (dto.getIcon() != null) entity.setIcon(dto.getIcon());
        if (dto.getFrequency() != null) entity.setFrequency(dto.getFrequency());
        if (dto.getCustomDays() != null) {
            entity.setCustomDays(dto.getCustomDays().stream().map(String::valueOf).collect(Collectors.joining(",")));
        }
        entity.setReminderHour(dto.getReminderHour());
        entity.setReminderMinute(dto.getReminderMinute());
        entity.setPaused(dto.isPaused());
        if (dto.getEnvironmentalImpactValue() > 0) {
            entity.setEnvironmentalImpactValue(dto.getEnvironmentalImpactValue());
        }

        // If completion dates are provided, sync them
        if (dto.getCompletionDates() != null) {
            syncCompletions(entity.getId(), entity.getUserId(), dto.getCompletionDates());
            recalculateStreaks(entity);
        } else {
            entity.setCurrentStreak(dto.getCurrentStreak());
            entity.setLongestStreak(dto.getLongestStreak());
        }

        HabitEntity saved = habitRepository.save(entity);
        return Optional.of(toDto(saved));
    }

    @Transactional
    public boolean deleteHabit(String habitId) {
        if (habitRepository.existsById(habitId)) {
            completionRepository.deleteByHabitId(habitId);
            habitRepository.deleteById(habitId);
            return true;
        }
        return false;
    }

    @Transactional
    public Optional<HabitDto> completeHabit(String habitId, String dateStr) {
        Optional<HabitEntity> opt = habitRepository.findById(habitId);
        if (opt.isEmpty()) return Optional.empty();

        HabitEntity habit = opt.get();
        LocalDate targetDate = dateStr != null && !dateStr.isEmpty()
                ? LocalDate.parse(dateStr, DATE_FORMATTER)
                : LocalDate.now();

        if (completionRepository.findByHabitIdAndCompletionDate(habitId, targetDate).isEmpty()) {
            completionRepository.save(new HabitCompletionEntity(habitId, habit.getUserId(), targetDate));
        }

        recalculateStreaks(habit);
        HabitEntity saved = habitRepository.save(habit);
        return Optional.of(toDto(saved));
    }

    @Transactional
    public Optional<HabitDto> undoCompletion(String habitId, String dateStr) {
        Optional<HabitEntity> opt = habitRepository.findById(habitId);
        if (opt.isEmpty()) return Optional.empty();

        HabitEntity habit = opt.get();
        LocalDate targetDate = dateStr != null && !dateStr.isEmpty()
                ? LocalDate.parse(dateStr, DATE_FORMATTER)
                : LocalDate.now();

        completionRepository.deleteByHabitIdAndCompletionDate(habitId, targetDate);

        recalculateStreaks(habit);
        HabitEntity saved = habitRepository.save(habit);
        return Optional.of(toDto(saved));
    }

    @Transactional
    public void seedDefaultHabits(String userId) {
        List<HabitEntity> existing = habitRepository.findByUserIdOrderByCreatedDateDesc(userId);
        if (!existing.isEmpty()) return;

        createHabit(userId, makeDefaultHabit(
                "Reusable Water Bottle",
                "Refill a reusable bottle instead of single-use plastics",
                "lifestyle",
                "water_drop_outlined",
                0.5
        ));

        createHabit(userId, makeDefaultHabit(
                "Eco Commuting",
                "Walk, cycle, or take public transit for short trips",
                "transport",
                "directions_bike_outlined",
                2.0
        ));

        createHabit(userId, makeDefaultHabit(
                "Recycle Waste",
                "Sort plastics, paper, and glass properly",
                "recycling",
                "recycling_outlined",
                0.4
        ));

        createHabit(userId, makeDefaultHabit(
                "Conserve Power",
                "Switch off unused appliances and lights",
                "energy",
                "lightbulb_outline",
                1.2
        ));
    }

    private HabitDto makeDefaultHabit(String name, String desc, String cat, String icon, double co2) {
        HabitDto dto = new HabitDto();
        dto.setId(UUID.randomUUID().toString());
        dto.setName(name);
        dto.setDescription(desc);
        dto.setCategory(cat);
        dto.setIcon(icon);
        dto.setFrequency("Daily");
        dto.setCreatedDate(LocalDateTime.now().toString());
        dto.setEnvironmentalImpactValue(co2);
        return dto;
    }

    private void syncCompletions(String habitId, String userId, List<String> dates) {
        completionRepository.deleteByHabitId(habitId);
        for (String dStr : dates) {
            try {
                LocalDate d = LocalDate.parse(dStr, DATE_FORMATTER);
                completionRepository.save(new HabitCompletionEntity(habitId, userId, d));
            } catch (Exception ignored) {}
        }
    }

    private void recalculateStreaks(HabitEntity habit) {
        List<HabitCompletionEntity> completions = completionRepository.findByHabitId(habit.getId());
        List<LocalDate> dates = completions.stream()
                .map(HabitCompletionEntity::getCompletionDate)
                .sorted()
                .distinct()
                .collect(Collectors.toList());

        if (dates.isEmpty()) {
            habit.setCurrentStreak(0);
            habit.setLongestStreak(0);
            return;
        }

        // Current streak
        LocalDate expected = LocalDate.now();
        int currentStreak = 0;
        for (int i = dates.size() - 1; i >= 0; i--) {
            LocalDate d = dates.get(i);
            if (d.equals(expected)) {
                currentStreak++;
                expected = expected.minusDays(1);
            } else if (d.isBefore(expected)) {
                break;
            }
        }

        // Longest streak
        int longestStreak = 1;
        int run = 1;
        for (int i = 1; i < dates.size(); i++) {
            if (dates.get(i).equals(dates.get(i - 1).plusDays(1))) {
                run++;
                if (run > longestStreak) longestStreak = run;
            } else {
                run = 1;
            }
        }

        habit.setCurrentStreak(currentStreak);
        habit.setLongestStreak(Math.max(habit.getLongestStreak(), Math.max(longestStreak, currentStreak)));
    }

    private HabitDto toDto(HabitEntity entity) {
        HabitDto dto = new HabitDto();
        dto.setId(entity.getId());
        dto.setName(entity.getName());
        dto.setDescription(entity.getDescription());
        dto.setCategory(entity.getCategory());
        dto.setIcon(entity.getIcon());
        dto.setFrequency(entity.getFrequency());

        if (entity.getCustomDays() != null && !entity.getCustomDays().isEmpty()) {
            List<Integer> days = Arrays.stream(entity.getCustomDays().split(","))
                    .map(String::trim)
                    .filter(s -> !s.isEmpty())
                    .map(Integer::parseInt)
                    .collect(Collectors.toList());
            dto.setCustomDays(days);
        }

        dto.setReminderHour(entity.getReminderHour());
        dto.setReminderMinute(entity.getReminderMinute());
        dto.setCreatedDate(entity.getCreatedDate() != null ? entity.getCreatedDate().toString() : LocalDateTime.now().toString());
        dto.setStartDate(entity.getStartDate() != null ? entity.getStartDate().toString() : null);
        dto.setCurrentStreak(entity.getCurrentStreak());
        dto.setLongestStreak(entity.getLongestStreak());
        dto.setPaused(entity.isPaused());
        dto.setEnvironmentalImpactValue(entity.getEnvironmentalImpactValue());

        List<String> completionDates = completionRepository.findByHabitId(entity.getId()).stream()
                .map(c -> c.getCompletionDate().format(DATE_FORMATTER))
                .sorted()
                .collect(Collectors.toList());
        dto.setCompletionDates(completionDates);

        return dto;
    }

    private LocalDateTime parseDateTime(String str, LocalDateTime fallback) {
        if (str == null || str.trim().isEmpty()) return fallback;
        try {
            return LocalDateTime.parse(str);
        } catch (Exception e) {
            try {
                return LocalDate.parse(str, DATE_FORMATTER).atStartOfDay();
            } catch (Exception e2) {
                return fallback;
            }
        }
    }
}
