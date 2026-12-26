---
name: ui-ux-design
description: Chuẩn thiết kế UI/UX cho Android Material Design 3 (XML + ViewBinding). Bắt buộc dùng khi tạo hoặc chỉnh sửa Activity, Fragment, Layout XML, hoặc luồng tương tác người dùng.
---

# Android UI/UX Design Checklist

1. **Material Design 3 & Hệ thống màu:**
   - Sử dụng `Theme.Material3.DayNight.*` và các token màu chuẩn (`?attr/colorPrimary`, `?attr/colorSurface`, `?attr/colorOnSurface`) để tự động hỗ trợ **Light/Dark Mode**. Không hardcode mã màu `#FFFFFF` hay `#000000` trong XML.
2. **Đầy đủ 4 trạng thái màn hình (UI States):**
   - Mọi màn hình gọi API/AI phải xử lý đủ: **Loading** (Shimmer/ProgressBar), **Success** (hiển thị dữ liệu), **Empty** (trạng thái trống có hướng dẫn), và **Error** (thông báo rõ ràng + nút Retry).
3. **Trải nghiệm mượt mà (Performance UI):**
   - Danh sách dài phải dùng `RecyclerView` kết hợp `ListAdapter` + `DiffUtil` (không dùng `notifyDataSetChanged()`).
   - Ảnh load qua `Glide` với placeholder và error image; ưu tiên định dạng `WebP`.
4. **Responsive & Accessibility:**
   - Dùng `ConstraintLayout` phẳng (tránh lồng nhiều `LinearLayout`), đơn vị `dp` cho kích thước và `sp` cho chữ.
   - Mọi nút/icon phải có `contentDescription`, vùng chạm tối thiểu `48dp x 48dp`.
   - Hỗ trợ bàn phím (`imeOptions`, `windowSoftInputMode="adjustResize"`) cho màn hình nhập liệu/chat AI.
