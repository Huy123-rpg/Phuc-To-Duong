package com.example.aimobileapp.ui;

import android.content.Intent;
import android.os.Build;
import android.os.Bundle;
import android.view.View;
import androidx.annotation.NonNull;
import androidx.appcompat.app.AppCompatActivity;
import com.example.aimobileapp.data.local.SecurePrefsManager;
import com.example.aimobileapp.data.model.AuthModels;
import com.example.aimobileapp.data.remote.AuthApiService;
import com.example.aimobileapp.databinding.ActivityLoginBinding;
import dagger.hilt.android.AndroidEntryPoint;
import javax.inject.Inject;
import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;

@AndroidEntryPoint
public class LoginActivity extends AppCompatActivity {

    private ActivityLoginBinding binding;
    @Inject AuthApiService authApiService;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        binding = ActivityLoginBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());

        binding.btnLogin.setOnClickListener(v -> submitLogin());
    }

    private void submitLogin() {
        String email = binding.etEmail.getText() != null ? binding.etEmail.getText().toString().trim() : "";
        String password = binding.etPassword.getText() != null ? binding.etPassword.getText().toString() : "";

        if (email.isEmpty() || password.isEmpty()) {
            showError("Vui lòng nhập đầy đủ email và mật khẩu");
            return;
        }

        setLoading(true);
        AuthModels.LoginRequest req = new AuthModels.LoginRequest(email, password, Build.ID, Build.MODEL);
        authApiService.login(req).enqueue(new Callback<>() {
            @Override
            public void onResponse(@NonNull Call<AuthModels.AuthResponse> call,
                                   @NonNull Response<AuthModels.AuthResponse> response) {
                if (isFinishing() || isDestroyed()) return;
                setLoading(false);
                if (response.isSuccessful() && response.body() != null) {
                    SecurePrefsManager prefs = new SecurePrefsManager(LoginActivity.this);
                    prefs.saveToken(response.body().accessToken);
                    prefs.saveRefreshToken(response.body().refreshToken);
                    startActivity(new Intent(LoginActivity.this, MainActivity.class));
                    finish();
                } else {
                    showError("Đăng nhập thất bại. Vui lòng kiểm tra lại thông tin.");
                }
            }

            @Override
            public void onFailure(@NonNull Call<AuthModels.AuthResponse> call, @NonNull Throwable t) {
                if (isFinishing() || isDestroyed()) return;
                setLoading(false);
                showError("Lỗi kết nối mạng: " + t.getMessage());
            }
        });
    }

    private void setLoading(boolean loading) {
        binding.progressBar.setVisibility(loading ? View.VISIBLE : View.GONE);
        binding.btnLogin.setEnabled(!loading);
        binding.tvError.setVisibility(View.GONE);
    }

    private void showError(String message) {
        binding.tvError.setText(message);
        binding.tvError.setVisibility(View.VISIBLE);
    }
}
