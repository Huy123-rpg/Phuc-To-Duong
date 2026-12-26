# PROJECT AGENT RULES

## 1. Quy tắc BẮT BUỘC kích hoạt Skills
- **Khi bắt đầu tính năng mới (> 2 files):** BẮT BUỘC lập kế hoạch (Plan) từng bước và chờ xác nhận trước khi viết code.
- **Khi sửa lỗi (Bugfix):** BẮT BUỘC đọc và tuân theo skill `systematic-debugging` (xác định nguyên nhân gốc từ log/stacktrace trước, không sửa thử nhiều lần).
- **Trước khi báo hoàn thành / tạo PR:** BẮT BUỘC chạy `ponytail-review` hoặc `ponytail-audit` để kiểm tra code thừa, memory leak, và logic trùng lặp.
- **Khi đụng vào API, Auth, Database, hoặc File cấu hình:** BẮT BUỘC đọc và tuân theo skill `security-audit`:
  - Không hardcode `AI_API_KEY`, mật khẩu SQL Server, hoặc JWT secret trong code.
  - Mọi query SQL Server phải dùng JPA/Parameterized Query (chống SQL Injection).
  - Trên Android, token phải lưu bằng `EncryptedSharedPreferences`, không log dữ liệu nhạy cảm ở bản Release.
- **Khi hoàn thành logic nghiệp vụ:** BẮT BUỘC áp dụng `tdd-verification` — chạy build/test thực tế (`mvn test` hoặc `./gradlew assembleDebug`) và báo cáo kết quả sau lần sửa cuối cùng.
- **Khi tạo hoặc sửa giao diện (Activity, Fragment, XML Layout):** BẮT BUỘC đọc và tuân theo skill `ui-ux-design` (Material 3, hỗ trợ Dark Mode, đủ 4 trạng thái Loading/Success/Empty/Error, vùng chạm >= 48dp).

## 2. Quy tắc Kỹ thuật (Tech Stack)
- **Android (`android-app/`):** Chỉ dùng Java 17, MVVM, ViewBinding, Retrofit2 + OkHttp3, Room, Hilt, Glide. Không dùng `AsyncTask` hay `findViewById`.
- **Backend (`backend/`):** Spring Boot 3 (Java 17), Microsoft SQL Server (Spring Data JPA), Redis (Rate Limit & Cache). Mọi secret đọc từ biến môi trường (`.env`).
- **Database Schema:** Bắt buộc bám sát file `database/PhucToDuong_schema.sql` (tên bảng, cột, kiểu dữ liệu `UNIQUEIDENTIFIER` / `DATETIMEOFFSET(3)`, soft delete `deleted_at`, và các quy tắc nghiệp vụ ở mục 16).

## 3. Quy tắc Git & Quản lý
- Không bao giờ commit file `.env`, `*.keystore`, `*.jks`, `local.properties`.
- Commit message theo chuẩn Conventional Commits (`feat:`, `fix:`, `chore:`, `refactor:`).
- Không push trực tiếp code chưa kiểm thử lên `main`; ưu tiên tách branch theo tính năng (`feat/ten-tinh-nang`).
