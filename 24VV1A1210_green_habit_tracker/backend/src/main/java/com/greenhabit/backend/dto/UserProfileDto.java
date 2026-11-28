package com.greenhabit.backend.dto;

import java.util.ArrayList;
import java.util.List;

public class UserProfileDto {
    private String id;
    private String name;
    private String email;
    private String avatarEmoji = "🌱";
    private int xp = 0;
    private List<String> unlockedAchievements = new ArrayList<>();
    private boolean onboardingComplete = true;
    private boolean isLoggedIn = true;

    public UserProfileDto() {}

    public UserProfileDto(String id, String name, String email, String avatarEmoji, int xp) {
        this.id = id;
        this.name = name;
        this.email = email;
        this.avatarEmoji = (avatarEmoji != null && !avatarEmoji.isEmpty()) ? avatarEmoji : "🌱";
        this.xp = xp;
        this.unlockedAchievements = new ArrayList<>();
        this.onboardingComplete = true;
        this.isLoggedIn = true;
    }

    public String getId() { return id; }
    public void setId(String id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getEmail() { return email; }
    public void setEmail(String email) { this.email = email; }

    public String getAvatarEmoji() { return avatarEmoji; }
    public void setAvatarEmoji(String avatarEmoji) { this.avatarEmoji = avatarEmoji; }

    public int getXp() { return xp; }
    public void setXp(int xp) { this.xp = xp; }

    public List<String> getUnlockedAchievements() { return unlockedAchievements; }
    public void setUnlockedAchievements(List<String> unlockedAchievements) { this.unlockedAchievements = unlockedAchievements; }

    public boolean isOnboardingComplete() { return onboardingComplete; }
    public void setOnboardingComplete(boolean onboardingComplete) { this.onboardingComplete = onboardingComplete; }

    public boolean isLoggedIn() { return isLoggedIn; }
    public void setLoggedIn(boolean loggedIn) { isLoggedIn = loggedIn; }
}
