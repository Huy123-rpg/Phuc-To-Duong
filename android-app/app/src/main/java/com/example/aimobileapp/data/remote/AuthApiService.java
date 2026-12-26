package com.example.aimobileapp.data.remote;

import com.example.aimobileapp.data.model.AuthModels;
import java.util.Map;
import retrofit2.Call;
import retrofit2.http.Body;
import retrofit2.http.POST;

public interface AuthApiService {
    @POST("api/v1/auth/register")
    Call<AuthModels.AuthResponse> register(@Body AuthModels.RegisterRequest request);

    @POST("api/v1/auth/login")
    Call<AuthModels.AuthResponse> login(@Body AuthModels.LoginRequest request);

    @POST("api/v1/auth/refresh")
    Call<AuthModels.AuthResponse> refresh(@Body Map<String, String> body);

    @POST("api/v1/auth/logout")
    Call<Map<String, String>> logout(@Body Map<String, String> body);
}
