package com.example.aimobileapp.data.model;

public class AuthModels {
    public static class LoginRequest {
        public String email;
        public String password;
        public String deviceId;
        public String deviceName;

        public LoginRequest(String email, String password, String deviceId, String deviceName) {
            this.email = email;
            this.password = password;
            this.deviceId = deviceId;
            this.deviceName = deviceName;
        }
    }

    public static class RegisterRequest {
        public String email;
        public String password;
        public String displayName;

        public RegisterRequest(String email, String password, String displayName) {
            this.email = email;
            this.password = password;
            this.displayName = displayName;
        }
    }

    public static class AuthResponse {
        public String accessToken;
        public String refreshToken;
        public String userId;
        public String email;
        public String displayName;
    }
}
