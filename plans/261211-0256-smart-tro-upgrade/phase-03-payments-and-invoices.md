---
phase: 3
title: "Thanh toán VietQR & Hóa đơn thông minh"
status: pending
priority: P1
effort: "1d"
dependencies: [2]
---

# Phase 3: Thanh toán VietQR & Hóa đơn thông minh

## Goal
Hiện đại hóa quy trình thu tiền trọ bằng mã VietQR động chuẩn Napas, hỗ trợ chủ trọ lập hóa đơn hàng loạt theo tháng và xuất/chia sẻ hóa đơn nhanh cho người thuê.

## Files to Create / Modify
- Modify: `pubspec.yaml` (thêm `share_plus`, `path_provider` nếu cần xuất ảnh chia sẻ)
- Create: `lib/services/vietqr_service.dart`
- Create: `lib/screens/landlord/batch_invoice_screen.dart`
- Modify: `lib/models/app_user.dart` (thêm `bankBin` / `bankName` / `bankAccount` / `bankOwner` tương thích ngược với `bankInfo` cũ)
- Modify: `lib/screens/landlord/landlord_settings_screen.dart`
- Modify: `lib/screens/common/invoice_detail_screen.dart`
- Modify: `lib/screens/landlord/dashboard_screen.dart` (nút mở nhanh Lập hóa đơn hàng loạt)

## Tasks & Steps

1. **Cấu hình ngân hàng & VietQR động (`VietQrService`):**
   - Trong `LandlordSettingsScreen`: thêm dropdown chọn ngân hàng phổ biến tại Việt Nam (MB, Vietcombank, Techcombank, BIDV, ACB, TPBank, VPBank, Agribank, Momo/VietinBank...) kèm mã BIN, Số tài khoản, Tên chủ tài khoản (vẫn giữ tương thích ngược với `bankInfo`).
   - Tạo `VietQrService.buildQrUrl(...)` sinh URL ảnh QR chuẩn VietQR (`https://img.vietqr.io/image/<BIN>-<ACCOUNT>-compact2.png?amount=<TOTAL>&addInfo=<CONTENT>&accountName=<NAME>`), có fallback hiển thị thông tin chuyển khoản text nếu mất mạng.
   - Trên `InvoiceDetailScreen`: hiển thị thẻ **Quét mã thanh toán VietQR** cho người thuê khi hóa đơn chưa `paid`, kèm nút copy STK và nội dung chuyển khoản 1 chạm.
2. **Lập hóa đơn hàng loạt (`BatchInvoiceScreen`):**
   - Liệt kê tất cả phòng `occupied` chưa có hóa đơn trong tháng được chọn.
   - Cho phép chủ trọ nhập nhanh chỉ số điện mới / nước mới / phí khác ngay trên danh sách, tự động tính tạm tính từng phòng và tổng doanh thu dự kiến.
   - Nút **Lập tất cả hóa đơn hợp lệ**: chạy tuần tự/batch ghi Firestore + gửi thông báo cho từng người thuê, hiển thị kết quả thành công/lỗi rõ ràng.
3. **Xuất & Chia sẻ hóa đơn:**
   - Bọc phần bảng kê hóa đơn trên `InvoiceDetailScreen` bằng `RepaintBoundary`, chuyển thành ảnh PNG và gọi `Share.shareXFiles` để chủ trọ/người thuê gửi nhanh qua Zalo/Messenger.

## Verification
- Unit test cho `VietQrService.buildQrUrl` (encode đúng số tiền, nội dung không dấu/URL-encoded, xử lý khi thiếu STK).
- Test UI `BatchInvoiceScreen` trên dữ liệu giả lập nhiều phòng.
