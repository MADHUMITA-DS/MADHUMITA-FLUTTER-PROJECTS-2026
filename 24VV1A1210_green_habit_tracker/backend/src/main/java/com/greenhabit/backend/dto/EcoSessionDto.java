package com.greenhabit.backend.dto;

import com.fasterxml.jackson.annotation.JsonProperty;

public class EcoSessionDto {
    private String activity;
    private int duration;

    @JsonProperty("co2_saved")
    private double co2Saved;

    @JsonProperty("resource_saved")
    private double resourceSaved;

    @JsonProperty("resource_unit")
    private String resourceUnit = "";

    private int xp;
    private String timestamp;

    public EcoSessionDto() {}

    public String getActivity() { return activity; }
    public void setActivity(String activity) { this.activity = activity; }

    public int getDuration() { return duration; }
    public void setDuration(int duration) { this.duration = duration; }

    public double getCo2Saved() { return co2Saved; }
    public void setCo2Saved(double co2Saved) { this.co2Saved = co2Saved; }

    public double getResourceSaved() { return resourceSaved; }
    public void setResourceSaved(double resourceSaved) { this.resourceSaved = resourceSaved; }

    public String getResourceUnit() { return resourceUnit; }
    public void setResourceUnit(String resourceUnit) { this.resourceUnit = resourceUnit; }

    public int getXp() { return xp; }
    public void setXp(int xp) { this.xp = xp; }

    public String getTimestamp() { return timestamp; }
    public void setTimestamp(String timestamp) { this.timestamp = timestamp; }
}
