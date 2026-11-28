package com.greenhabit.backend.dto;

import com.fasterxml.jackson.annotation.JsonProperty;

public class DailyRecordDto {
    private String date;
    private double score = 1.0;

    @JsonProperty("co2_saved")
    private double co2Saved = 0.0;

    private String timestamp;

    public DailyRecordDto() {}

    public DailyRecordDto(String date, double score, double co2Saved, String timestamp) {
        this.date = date;
        this.score = score;
        this.co2Saved = co2Saved;
        this.timestamp = timestamp;
    }

    public String getDate() { return date; }
    public void setDate(String date) { this.date = date; }

    public double getScore() { return score; }
    public void setScore(double score) { this.score = score; }

    public double getCo2Saved() { return co2Saved; }
    public void setCo2Saved(double co2Saved) { this.co2Saved = co2Saved; }

    public String getTimestamp() { return timestamp; }
    public void setTimestamp(String timestamp) { this.timestamp = timestamp; }
}
