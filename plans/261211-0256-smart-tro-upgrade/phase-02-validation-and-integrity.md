---
phase: 2
title: "Validation & Toàn vẹn nghiệp vụ"
status: pending
priority: P1
effort: "1d"
dependencies: [1]
---

# Phase 2: Validation & Toàn vẹn nghiệp vụ

## Goal
Nâng cấp kiểm tra dữ liệu đầu vào và ràng buộc nghiệp vụ cho phòng, chỉ số điện nước, hóa đơn và quy trình trả phòng để tránh sai sót nhập liệu và lỗi dữ liệu.

## Files to Create / Modify
- Modify: `lib/core/validators.dart`
- Modify: `lib/services/invoice_calculator.dart`
- Modify: `lib/services/firestore_service.dart`
- Modify: `lib/providers/room_provider.dart`
- Modify: `lib/providers/invoice_provider.dart`
- Modify: `lib/screens/landlord/room_form_screen.dart`
- Modify: `lib/screens/landlord/room_detail_screen.dart`
- Modify: `lib/screens/landlord/invoice_form_screen.dart`
- Modify: `lib/screens/common/invoice_detail_screen.dart`

## Tasks & Steps

1. **Nâng cấp `Validators` (`lib/core/validators.dart`):**
   - `password`: yêu cầu tối thiểu 8 ký tự, có ít nhất 1 chữ cái và 1 chữ số (giữ thông báo tiếng Việt rõ ràng).
   - `phone`: hỗ trợ chuẩn hóa khoảng trắng/dấu gạch và đầu số `+84` hoặc `0` (10 số hợp lệ tại Việt Nam).
   - Thêm giới hạn biên độ hợp lý: `floor` (`1..50`), `area` (`5..500 m²`), `maxPeople` (`1..20`), `roomPrice` (`>= 100.000₫`), `meterReading` (cảnh báo nếu mức tiêu thụ bất thường > ngưỡng cấu hình, vd: điện > 2.000 kWh hoặc nước > 200 m³/tháng).
   - Thêm validator `bankAccount` (chỉ số/chữ không dấu, 6–20 ký tự) và `cccd` (đúng 12 chữ số cho Phase 4).
2. **Chống trùng tên phòng trong cùng nhà trọ:**
   - Trong `RoomProvider` / `RoomFormScreen`: kiểm tra `name.trim().toLowerCase()` không trùng với phòng khác của cùng `landlordId` khi tạo mới hoặc đổi tên phòng.
3. **Cảnh báo chỉ số đột biến & Sửa hóa đơn chưa thanh toán:**
   - Trên `InvoiceFormScreen`: nếu `electricNew - electricOld > 1000` hoặc `waterNew - waterOld > 100` (hoặc cả hai đều bằng `0`), hiển thị hộp thoại xác nhận trước khi lưu để tránh gõ nhầm.
   - Bổ sung chức năng **Sửa hóa đơn** (khi `status == 'unpaid'`): cho phép chủ trọ chỉnh sửa chỉ số/phí khác và tự động cập nhật lại `electricIndex`/`waterIndex` của phòng trong transaction.
4. **Ràng buộc trả phòng an toàn:**
   - Trong `RoomDetailScreen` & `FirestoreService.checkoutTenant`: kiểm tra các hóa đơn `unpaid`/`pending` của phòng đó; hiển thị rõ tổng tiền chưa thu trong dialog xác nhận (hoặc chặn nếu còn hóa đơn `pending` chưa xác nhận) để chủ trọ không vô tình xóa mất dấu vết công nợ.

## Verification
- Chạy `flutter test test/unit/validators_formatters_test.dart` và `flutter test test/unit/invoice_calculator_test.dart`.
- Kiểm tra thủ công các form tạo phòng trùng tên, nhập chỉ số điện nước sai/tăng đột biến, và sửa hóa đơn `unpaid`.
