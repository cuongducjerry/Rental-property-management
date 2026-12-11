---
phase: 5
title: "Thông báo thiết bị & Ảnh sự cố"
status: pending
priority: P2
effort: "1d"
dependencies: [3, 4]
---

# Phase 5: Thông báo thiết bị & Ảnh sự cố

## Goal
Nâng cấp thông báo về máy người dùng bằng lịch nhắc cục bộ tự động (hạn đóng tiền, chốt số điện nước, hết hạn hợp đồng) không tốn phí server, và bổ sung đính kèm ảnh nén Base64 khi báo cáo sự cố (vẫn giữ form text nếu người dùng không chọn ảnh).

## Files to Create / Modify
- Modify: `pubspec.yaml` (thêm `timezone`, `image_picker`, `flutter_image_compress`)
- Modify: `lib/services/local_notification_service.dart`
- Modify: `lib/providers/notification_provider.dart`
- Modify: `lib/providers/invoice_provider.dart` & `lib/providers/contract_provider.dart` (kích hoạt đồng bộ lịch nhắc)
- Modify: `lib/models/issue_report.dart` (thêm `List<String> imageBase64List`, mặc định `[]`)
- Modify: `lib/services/firestore_service.dart` (lưu `imageBase64List` có kiểm tra kích thước)
- Modify: `lib/providers/issue_provider.dart`
- Modify: `lib/screens/tenant/report_issue_screen.dart` (chọn/chụp tối đa 2 ảnh, nén < 150KB/ảnh, có thể bỏ qua)
- Modify: `lib/screens/common/issue_list_screen.dart` (hiển thị ảnh thu nhỏ + phóng to xem chi tiết sự cố)
- Modify: `android/app/src/main/AndroidManifest.xml` (kiểm tra quyền camera/gallery/schedule exact alarm nếu cần)

## Tasks & Steps

1. **Nâng cấp `LocalNotificationService` với Scheduled Notifications:**
   - Khởi tạo `timezone` (`Asia/Ho_Chi_Minh`) trong `LocalNotificationService.init()`.
   - Thêm `scheduleReminder({id, title, body, scheduledAt})` (dùng `AndroidScheduleMode.inexactAllowWhileIdle` để không đòi quyền `SCHEDULE_EXACT_ALARM` nhạy cảm trên Android 14+) và `cancelReminder(id)`.
   - Thêm hàm đồng bộ lịch nhắc tự động:
     - **Người thuê:** đặt lịch nhắc trước hạn đóng tiền 2 ngày (`dueDate - 2d`) và đúng ngày hạn (`dueDate`) cho các hóa đơn `unpaid`; tự hủy lịch khi hóa đơn chuyển `paid`.
     - **Chủ trọ:** đặt lịch nhắc hàng tháng (ngày 28) để chốt chỉ số điện nước & lập hóa đơn; đặt lịch nhắc hợp đồng sắp hết hạn (trước 7 ngày).
   - Khi mở app (`_firstSnapshot`), nếu có thông báo chưa đọc mới từ phiên trước, hiển thị tóm tắt 1 thông báo tổng hợp (vd: `"Bạn có N thông báo chưa đọc"`) thay vì im lặng hoàn toàn.
2. **Đính kèm ảnh sự cố (100% miễn phí trên Firestore Spark):**
   - Trong `ReportIssueScreen`: thêm phần tùy chọn "Đính kèm ảnh minh họa (tối đa 2 ảnh, không bắt buộc)" dùng `ImagePicker` (Camera / Thư viện).
   - Nén ảnh bằng `flutter_image_compress` (max width/height `800px`, JPEG quality `55`), kiểm tra kích thước sau nén `<= 150KB` trước khi encode Base64. Nếu vượt quá hoặc người dùng không chọn ảnh, báo lỗi nhẹ hoặc cho phép gửi form text bình thường.
   - Trong `IssueListScreen` (`_IssueDetailSheet`): decode Base64 hiển thị thumbnail, bấm vào để mở dialog phóng to ảnh (`InteractiveViewer`).

## Verification
- Kiểm tra kích thước payload Base64 luôn `< 150KB/ảnh` (tổng document `issues` < `350KB`, an toàn dưới mức `1MB` của Firestore).
- Test `ReportIssueScreen` cả 2 trường hợp: gửi có ảnh và gửi không có ảnh.
- Test đặt/hủy lịch nhắc trong `LocalNotificationService` khi hóa đơn tạo mới và khi thanh toán xong.
