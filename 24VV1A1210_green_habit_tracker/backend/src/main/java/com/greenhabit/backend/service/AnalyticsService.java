package com.greenhabit.backend.service;

import com.greenhabit.backend.dto.DailyRecordDto;
import com.greenhabit.backend.dto.EcoSessionDto;
import com.greenhabit.backend.model.DailyQuestEntity;
import com.greenhabit.backend.model.DailyRecordEntity;
import com.greenhabit.backend.model.EcoSessionEntity;
import com.greenhabit.backend.repository.DailyQuestRepository;
import com.greenhabit.backend.repository.DailyRecordRepository;
import com.greenhabit.backend.repository.EcoSessionRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;

@Service
public class AnalyticsService {

    private static final DateTimeFormatter DATE_FORMATTER = DateTimeFormatter.ofPattern("yyyy-MM-dd");

    private final EcoSessionRepository ecoSessionRepository;
    private final DailyRecordRepository dailyRecordRepository;
    private final DailyQuestRepository dailyQuestRepository;

    public AnalyticsService(EcoSessionRepository ecoSessionRepository,
                            DailyRecordRepository dailyRecordRepository,
                            DailyQuestRepository dailyQuestRepository) {
        this.ecoSessionRepository = ecoSessionRepository;
        this.dailyRecordRepository = dailyRecordRepository;
        this.dailyQuestRepository = dailyQuestRepository;
    }

    // Eco Sessions
    @Transactional(readOnly = true)
    public List<EcoSessionDto> getEcoSessions(String userId) {
        return ecoSessionRepository.findByUserIdOrderByCreatedAtDesc(userId).stream()
                .map(this::toDto)
                .collect(Collectors.toList());
    }

    @Transactional
    public EcoSessionDto saveEcoSession(String userId, EcoSessionDto dto) {
        EcoSessionEntity entity = new EcoSessionEntity();
        entity.setUserId(userId);
        entity.setActivityName(dto.getActivity() != null ? dto.getActivity() : "Eco Action");
        entity.setDurationSeconds(dto.getDuration());
        entity.setCo2Saved(dto.getCo2Saved());
        entity.setResourceSaved(dto.getResourceSaved());
        entity.setResourceUnit(dto.getResourceUnit() != null ? dto.getResourceUnit() : "");
        entity.setXpEarned(dto.getXp());
        entity.setCreatedAt(LocalDateTime.now());

        EcoSessionEntity saved = ecoSessionRepository.save(entity);

        // Also add CO2 impact to today's daily record
        addImpactToToday(userId, dto.getCo2Saved());

        return toDto(saved);
    }

    // Daily Records
    @Transactional(readOnly = true)
    public List<DailyRecordDto> getDailyRecords(String userId) {
        return dailyRecordRepository.findByUserIdOrderByRecordDateDesc(userId).stream()
                .map(this::toDto)
                .collect(Collectors.toList());
    }

    @Transactional
    public DailyRecordDto saveDailyRecord(String userId, DailyRecordDto dto) {
        LocalDate date = dto.getDate() != null && !dto.getDate().isEmpty()
                ? LocalDate.parse(dto.getDate(), DATE_FORMATTER)
                : LocalDate.now();

        DailyRecordEntity entity = dailyRecordRepository.findByUserIdAndRecordDate(userId, date)
                .orElseGet(() -> new DailyRecordEntity(userId, date, dto.getScore(), dto.getCo2Saved()));

        entity.setScore(dto.getScore());
        entity.setCo2Saved(dto.getCo2Saved());

        DailyRecordEntity saved = dailyRecordRepository.save(entity);
        return toDto(saved);
    }

    @Transactional
    public void addImpactToToday(String userId, double additionalCo2) {
        LocalDate today = LocalDate.now();
        DailyRecordEntity entity = dailyRecordRepository.findByUserIdAndRecordDate(userId, today)
                .orElseGet(() -> new DailyRecordEntity(userId, today, 1.0, 0.0));

        entity.setCo2Saved(entity.getCo2Saved() + additionalCo2);
        dailyRecordRepository.save(entity);
    }

    // Daily Quest
    @Transactional(readOnly = true)
    public boolean isQuestCompletedToday(String userId) {
        LocalDate today = LocalDate.now();
        return dailyQuestRepository.findByUserIdAndQuestDate(userId, today)
                .map(DailyQuestEntity::isCompleted)
                .orElse(false);
    }

    @Transactional
    public void markQuestCompletedToday(String userId) {
        LocalDate today = LocalDate.now();
        DailyQuestEntity entity = dailyQuestRepository.findByUserIdAndQuestDate(userId, today)
                .orElseGet(() -> new DailyQuestEntity(userId, today, false));

        entity.setCompleted(true);
        dailyQuestRepository.save(entity);
    }

    private EcoSessionDto toDto(EcoSessionEntity entity) {
        EcoSessionDto dto = new EcoSessionDto();
        dto.setActivity(entity.getActivityName());
        dto.setDuration(entity.getDurationSeconds());
        dto.setCo2Saved(entity.getCo2Saved());
        dto.setResourceSaved(entity.getResourceSaved());
        dto.setResourceUnit(entity.getResourceUnit());
        dto.setXp(entity.getXpEarned());
        dto.setTimestamp(entity.getCreatedAt() != null ? entity.getCreatedAt().toString() : LocalDateTime.now().toString());
        return dto;
    }

    private DailyRecordDto toDto(DailyRecordEntity entity) {
        DailyRecordDto dto = new DailyRecordDto();
        dto.setDate(entity.getRecordDate().format(DATE_FORMATTER));
        dto.setScore(entity.getScore());
        dto.setCo2Saved(entity.getCo2Saved());
        dto.setTimestamp(entity.getCreatedAt() != null ? entity.getCreatedAt().toString() : LocalDateTime.now().toString());
        return dto;
    }
}
