<<<<<<< HEAD
# AI Mobile App (Android Java + Backend Proxy)

Dự án ứng dụng Android viết bằng **Java** tích hợp AI thông qua **Backend Proxy** trên VPS để đảm bảo **bảo mật (không lộ AI API Key)**, **tối ưu chi phí** và **hiệu năng cao**.

## Cấu trúc thư mục

- `android-app/` — Ứng dụng Android (Java 17, MVVM, ViewBinding, Retrofit2 + OkHttp3, Room, EncryptedSharedPreferences, Hilt, R8/ProGuard).
- `backend/` — Backend Proxy (Spring Boot 3, Java 17, Redis) triển khai trên VPS sau Nginx + SSL.

## Hướng dẫn nhanh

1. **Android App:** Mở thư mục `android-app/` bằng **Android Studio**, cập nhật `BASE_URL` trong `app/build.gradle` thành domain VPS của bạn (ví dụ `https://api.yourdomain.com/`), sau đó Sync Gradle và chạy.
2. **Backend Proxy:** Trên VPS, copy `backend/.env.example` thành `.env`, điền `AI_API_KEY` thật, cài Redis + Nginx + Let's Encrypt SSL và chạy Spring Boot (`mvn spring-boot:run` hoặc đóng gói `.jar`).
3. **Git:** Đã cấu hình `.gitignore` để chặn commit file `.env`, `local.properties`, `*.keystore`, `*.jks`, và thư mục `build/`.
=======
# Phuc-To-Duong
Mobile App
>>>>>>> d2297828133c2edda52285123ee0a52ba812541b
