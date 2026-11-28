package com.greenhabit.backend.dto;

import java.util.ArrayList;
import java.util.List;

public class HabitDto {
    private String id;
    private String name;
    private String description = "";
    private String category = "lifestyle";
    private String icon = "eco_outlined";
    private String frequency = "Daily";
    private List<Integer> customDays = new ArrayList<>();
    private Integer reminderHour;
    private Integer reminderMinute;
    private String createdDate;
    private String startDate;
    private List<String> completionDates = new ArrayList<>();
    private int currentStreak = 0;
    private int longestStreak = 0;
    private boolean paused = false;
    private double environmentalImpactValue = 1.0;

    public HabitDto() {}

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getDescription() { return description; }
    public void setDescription(String description) { this.description = description; }

    public String getCategory() { return category; }
    public void setCategory(String category) { this.category = category; }

    public String getIcon() { return icon; }
    public void setIcon(String icon) { this.icon = icon; }

    public String getFrequency() { return frequency; }
    public void setFrequency(String frequency) { this.frequency = frequency; }

    public List<Integer> getCustomDays() { return customDays; }
    public void setCustomDays(List<Integer> customDays) { this.customDays = customDays != null ? customDays : new ArrayList<>(); }

    public Integer getReminderHour() { return reminderHour; }
    public void setReminderHour(Integer reminderHour) { this.reminderHour = reminderHour; }

    public Integer getReminderMinute() { return reminderMinute; }
    public void setReminderMinute(Integer reminderMinute) { this.reminderMinute = reminderMinute; }

    public String getCreatedDate() { return createdDate; }
    public void setCreatedDate(String createdDate) { this.createdDate = createdDate; }

    public String getStartDate() { return startDate; }
    public void setStartDate(String startDate) { this.startDate = startDate; }

    public List<String> getCompletionDates() { return completionDates; }
    public void setCompletionDates(List<String> completionDates) { this.completionDates = completionDates != null ? completionDates : new ArrayList<>(); }

    public int getCurrentStreak() { return currentStreak; }
    public void setCurrentStreak(int currentStreak) { this.currentStreak = currentStreak; }

    public int getLongestStreak() { return longestStreak; }
    public void setLongestStreak(int longestStreak) { this.longestStreak = longestStreak; }

    public boolean isPaused() { return paused; }
    public void setPaused(boolean paused) { this.paused = paused; }

    public double getEnvironmentalImpactValue() { return environmentalImpactValue; }
    public void setEnvironmentalImpactValue(double environmentalImpactValue) { this.environmentalImpactValue = environmentalImpactValue; }
}
