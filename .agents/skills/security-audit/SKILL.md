---
name: security-audit
description: Kiểm tra bảo mật cho Android Java, Spring Boot, SQL Server và AI API. Bắt buộc dùng khi sửa Auth, API, Database hoặc cấu hình.
---

# Security Audit Checklist

1. **Secrets & Keys:** Đảm bảo không có `AI_API_KEY`, password SQL Server, JWT secret bị hardcode. Mọi secret phải nằm trong `.env` (Backend) hoặc `BuildConfig` / `EncryptedSharedPreferences` (Android).
2. **SQL Server:** Mọi truy vấn phải dùng Spring Data JPA hoặc Parameterized Query; tuyệt đối không nối chuỗi SQL.
3. **Android Release:** Kiểm tra `minifyEnabled true` (R8/ProGuard) và `usesCleartextTraffic="false"` trong `AndroidManifest.xml`.
4. **Rate Limit & Auth:** Đảm bảo endpoint AI trên Backend có kiểm tra JWT và giới hạn tần suất gọi (Redis) để tránh lạm dụng AI API.
