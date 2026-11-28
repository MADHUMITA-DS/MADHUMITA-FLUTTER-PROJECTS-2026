package com.greenhabit.backend.dto;

public class AuthResponse {
    private boolean success;
    private String message;
    private boolean alreadyExists;
    private String token;
    private UserProfileDto profile;

    public AuthResponse() {}

    public static AuthResponse ok(String message, UserProfileDto profile) {
        AuthResponse res = new AuthResponse();
        res.success = true;
        res.message = message;
        res.alreadyExists = false;
        res.profile = profile;
        res.token = profile != null ? profile.getId() : null;
        return res;
    }

    public static AuthResponse failure(String message, boolean alreadyExists) {
        AuthResponse res = new AuthResponse();
        res.success = false;
        res.message = message;
        res.alreadyExists = alreadyExists;
        return res;
    }

    public boolean isSuccess() { return success; }
    public void setSuccess(boolean success) { this.success = success; }

    public String getMessage() { return message; }
    public void setMessage(String message) { this.message = message; }

    public boolean isAlreadyExists() { return alreadyExists; }
    public void setAlreadyExists(boolean alreadyExists) { this.alreadyExists = alreadyExists; }

    public String getToken() { return token; }
    public void setToken(String token) { this.token = token; }

    public UserProfileDto getProfile() { return profile; }
    public void setProfile(UserProfileDto profile) { this.profile = profile; }
}
