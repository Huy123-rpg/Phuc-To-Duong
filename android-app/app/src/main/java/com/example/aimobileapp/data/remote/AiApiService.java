package com.example.aimobileapp.data.remote;

import java.util.Map;
import retrofit2.Call;
import retrofit2.http.Body;
import retrofit2.http.POST;

public interface AiApiService {
    @POST("api/v1/ai/chat")
    Call<Map<String, Object>> sendPrompt(@Body Map<String, String> body);
}
