---
phase: 6
title: "Kiểm thử & Xác minh chi tiết"
status: pending
priority: P1
effort: "1d"
dependencies: [1, 2, 3, 4, 5]
---

# Phase 6: Kiểm thử & Xác minh chi tiết

## Goal
Xây dựng bộ kiểm thử tự động (Unit + Widget) và kịch bản kiểm thử chức năng chi tiết (Security Rules, Validation, VietQR, Hợp đồng, Thông báo, Ảnh sự cố) để đảm bảo toàn bộ hệ thống ổn định trước khi build release.

## Files to Create / Modify
- Modify: `test/unit/validators_formatters_test.dart`
- Modify: `test/unit/invoice_calculator_test.dart`
- Modify: `test/unit/models_test.dart`
- Create: `test/unit/vietqr_and_contract_test.dart`
- Modify: `test/widget_test.dart`
- Create: `test/widget/new_features_widget_test.dart`

## Tasks & Steps

1. **Mở rộng Unit Tests (`test/unit/`):**
   - `validators_formatters_test.dart`: test mật khẩu mạnh (`>= 8` ký tự, chữ + số), SĐT (`0...` và `+84...`), CCCD 12 số, biên độ diện tích/giá/tầng/`maxPeople`, `bankAccount`, `meterReading` đột biến.
   - `vietqr_and_contract_test.dart`: test `VietQrService.buildQrUrl` (đủ thông tin, thiếu STK, ký tự đặc biệt trong nội dung), test `Contract` (`daysRemaining`, `isExpiringSoon`, `isExpired`), test `RoomResident` & kiểm tra giới hạn `maxPeople`.
   - `models_test.dart`: test serialize/deserialize `Contract`, `RoomResident`, `IssueReport` (có và không có `imageBase64List`), `AppUser` (các trường ngân hàng mới & tương thích ngược `bankInfo`).
2. **Mở rộng Widget Tests (`test/widget/`):**
   - `widget_test.dart`: cập nhật test form đăng ký/đăng nhập theo rule mật khẩu mới, `AuthGate` điều hướng theo vai trò.
   - `new_features_widget_test.dart`:
     - Test `InvoiceDetailScreen` hiển thị thẻ VietQR khi chưa thanh toán và ẩn khi đã `paid`.
     - Test `BatchInvoiceScreen` nhập chỉ số và tính tổng tiền nhiều phòng cùng lúc.
     - Test `ReportIssueScreen` submit hợp lệ cả khi không có ảnh và khi có mock ảnh.
     - Test `ResidentsScreen` chặn thêm người khi đã đạt `maxPeople`.
3. **Ma trận kiểm thử chức năng & bảo mật (Functional & Security Test Matrix):**
   - **Bảo mật (`firestore.rules`):**
     - [ ] Người thuê A đọc user của Chủ trọ B (không phải chủ trọ của mình) → **Bị từ chối (`permission-denied`)**.
     - [ ] Người thuê tự update `role: 'landlord'` hoặc `roomId` của phòng khác → **Bị từ chối**.
     - [ ] Người thuê bấm "Tôi đã chuyển khoản" trên hóa đơn đã `paid` → **Bị từ chối**.
     - [ ] User lạ tạo notification spam cho user khác → **Bị từ chối**.
   - **Validation & Nghiệp vụ:**
     - [ ] Tạo phòng trùng tên trong cùng nhà trọ → **Báo lỗi, không cho lưu**.
     - [ ] Nhập chỉ số điện mới tăng > 1.000 kWh → **Hiện hộp thoại cảnh báo xác nhận**.
     - [ ] Trả phòng khi còn hóa đơn `pending`/`unpaid` → **Cảnh báo rõ tổng nợ / chặn theo rule**.
   - **Thanh toán & Hợp đồng & Thông báo:**
     - [ ] Cấu hình ngân hàng → mở hóa đơn người thuê → hiển thị đúng mã VietQR với đúng số tiền & nội dung.
     - [ ] Lập hóa đơn hàng loạt cho 3 phòng cùng lúc → tạo đủ 3 hóa đơn & 3 thông báo.
     - [ ] Tạo hợp đồng + thêm thành viên vượt `maxPeople` → chặn ở mức giới hạn.
     - [ ] Tạo hóa đơn mới cho người thuê → `LocalNotificationService` lên lịch nhắc trước hạn 2 ngày; khi chủ trọ xác nhận đã thu → hủy lịch nhắc.
     - [ ] Báo sự cố kèm 1–2 ảnh → ảnh nén < 150KB, chủ trọ mở chi tiết xem và phóng to được ảnh.

## Verification
- `flutter analyze` → `No issues found!`
- `flutter test` → tất cả unit test và widget test pass 100%.
- `flutter build apk --release` → build thành công APK release và test smoke trên 2 máy ảo/thiết bị.
