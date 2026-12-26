---
name: systematic-debugging
description: Quy trình debug có hệ thống — tìm nguyên nhân gốc trước khi sửa code. Bắt buộc dùng khi xử lý bug hoặc lỗi build/runtime.
---

# Systematic Debugging

1. **Thu thập bằng chứng:** Đọc đầy đủ stacktrace, logcat (Android) hoặc console log (Spring Boot), và tái hiện lỗi.
2. **Khoanh vùng:** Xác định chính xác file, dòng code, và dữ liệu đầu vào gây lỗi. Không đoán mò.
3. **Đưa ra giả thuyết:** Giải thích rõ *tại sao* lỗi xảy ra trước khi sửa.
4. **Sửa tối thiểu:** Chỉ sửa đúng nguyên nhân gốc, không refactor lan man.
5. **Xác minh:** Chạy lại test/build để chắc chắn lỗi đã hết và không phát sinh lỗi mới.
