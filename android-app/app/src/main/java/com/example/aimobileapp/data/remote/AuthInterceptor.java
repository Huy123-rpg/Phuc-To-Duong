package com.example.aimobileapp.data.remote;

import androidx.annotation.NonNull;
import com.example.aimobileapp.data.local.SecurePrefsManager;
import java.io.IOException;
import okhttp3.Interceptor;
import okhttp3.Request;
import okhttp3.Response;

public class AuthInterceptor implements Interceptor {
    private final SecurePrefsManager prefs;

    public AuthInterceptor(SecurePrefsManager prefs) {
        this.prefs = prefs;
    }

    @NonNull
    @Override
    public Response intercept(@NonNull Chain chain) throws IOException {
        Request original = chain.request();
        String token = prefs.getToken();
        if (token == null || original.url().encodedPath().startsWith("/api/v1/auth/")) {
            return chain.proceed(original);
        }
        Request authorized = original.newBuilder()
                .header("Authorization", "Bearer " + token)
                .build();
        return chain.proceed(authorized);
    }
}
