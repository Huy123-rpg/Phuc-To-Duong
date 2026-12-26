---
name: tdd-verification
description: Viết test và xác minh build thực tế trước khi kết thúc tác vụ.
---

# TDD & Verification

1. **Viết Test:** Với mỗi service/controller mới ở Backend hoặc Repository/ViewModel ở Android, viết unit test kiểm tra cả case thành công và case lỗi.
2. **Chạy kiểm tra thực tế:**
   - Backend: chạy `mvn test` trong `backend/`.
   - Android: chạy `./gradlew testDebugUnitTest` hoặc `./gradlew assembleDebug` trong `android-app/`.
3. **Báo cáo trung thực:** Chỉ báo hoàn thành khi tất cả test/build đều pass sau lần chỉnh sửa cuối cùng.
