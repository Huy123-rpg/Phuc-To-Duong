package com.example.aibackend.controller;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api/v1/ai")
public class AiProxyController {

    @Value("${ai.api.url}")
    private String aiApiUrl;

    @Value("${ai.api.key:}")
    private String aiApiKey;

    @PostMapping("/chat")
    public ResponseEntity<Map<String, Object>> chat(@RequestBody Map<String, String> request) {
        String prompt = request.getOrDefault("prompt", "");
        if (prompt.isBlank()) {
            return ResponseEntity.badRequest().body(Map.of("error", "Prompt không được để trống"));
        }
        // TODO: Kiểm tra Rate Limit trên Redis, gọi RestClient/WebClient tới aiApiUrl với Bearer aiApiKey
        return ResponseEntity.ok(Map.of(
                "status", "ok",
                "message", "Backend Proxy đã nhận prompt: " + prompt
        ));
    }
}
