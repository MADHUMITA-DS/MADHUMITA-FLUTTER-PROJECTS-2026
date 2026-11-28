package com.greenhabit.backend.dto;

public class CompleteHabitRequest {
    private String date; // YYYY-MM-DD format, optional

    public CompleteHabitRequest() {}

    public CompleteHabitRequest(String date) {
        this.date = date;
    }

    public String getDate() { return date; }
    public void setDate(String date) { this.date = date; }
}
