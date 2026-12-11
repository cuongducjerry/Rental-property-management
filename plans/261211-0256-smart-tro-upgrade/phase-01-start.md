---
phase: 1
title: "Bảo mật Rules & Xác thực"
status: pending
priority: P1
effort: "1d"
dependencies: []
---

# Phase 1: Bảo mật Rules & Xác thực

## Goal
Khóa chặt phân quyền trên Cloud Firestore để ngăn leo thang đặc quyền, đọc chéo dữ liệu giữa các nhà trọ, giả mạo trạng thái hóa đơn/thông báo, đồng thời bổ sung đổi mật khẩu và xác minh email trong ứng dụng.

## Files to Create / Modify
- Modify: `firestore.rules`
- Modify: `lib/services/auth_service.dart`
- Modify: `lib/providers/auth_provider.dart`
- Modify: `lib/screens/common/profile_screen.dart`
- Modify: `lib/app.dart` (tùy chọn hiển thị banner nhắc xác minh email nếu chưa verify)

## Tasks & Steps

1. **Siết chặt `firestore.rules` cho `users/{uid}`:**
   - Giới hạn `allow read`: chỉ đọc được khi `isMe(uid)` hoặc là chủ trọ của user đó (`resource.data.landlordId == request.auth.uid`), hoặc người thuê đang thuê phòng của chủ trọ đó (`get(/databases/$(database)/documents/users/$(request.auth.uid)).data.landlordId == uid`).
   - `allow create`: bắt buộc `isMe(uid)`, `request.resource.data.role in ['landlord', 'tenant']`, `request.resource.data.roomId == null`, `request.resource.data.landlordId == null`.
   - `allow update`: khi `isMe(uid)`, **cấm thay đổi** `role`, `uid`, `createdAt`, `email`, và nếu là `landlord` không tự ý gắn `roomId`; chỉ cho phép chủ trọ gỡ `landlordId`/`roomId` về `null` khi trả phòng.
2. **Siết chặt `firestore.rules` cho `rooms/{roomId}`:**
   - Giới hạn `allow read`: chủ trọ sở hữu (`resource.data.landlordId == request.auth.uid`), người đang thuê (`resource.data.tenantId == request.auth.uid`), hoặc cho phép query đúng `inviteCode` khi phòng đang `vacant` (`resource.data.status == 'vacant'`).
   - `allow update` cho người thuê vào phòng: bắt buộc `resource.data.status == 'vacant' && resource.data.tenantId == null`, và `request.resource.data.status == 'occupied' && request.resource.data.tenantId == request.auth.uid`, chỉ đổi `['tenantId', 'tenantName', 'tenantPhone', 'status']`.
3. **Siết chặt `invoices`, `issues`, `notifications` & thêm rules cho `contracts`, `residents`:**
   - `invoices`: người thuê chỉ được chuyển `status` từ `'unpaid'` → `'pending'` (bắt buộc `resource.data.status == 'unpaid' && request.resource.data.status == 'pending'`). Chủ trọ chỉ tạo/xóa hóa đơn thuộc `landlordId == request.auth.uid`.
   - `issues`: người thuê tạo sự cố phải khớp `tenantId == request.auth.uid` và thuộc đúng `roomId`/`landlordId` trong hồ sơ `users/$(request.auth.uid)`.
   - `notifications`: chỉ cho phép tạo thông báo nếu người gửi là chủ trọ của người nhận hoặc người thuê của chủ trọ đó (kiểm tra liên kết `landlordId`), tránh spam user lạ.
   - Khai báo rules cho collection `contracts` và `residents` (chuẩn bị cho Phase 4).
4. **Nâng cấp `AuthService` & `AuthProvider`:**
   - Thêm `changePassword(currentPassword, newPassword)` có bước **re-authenticate** (`EmailAuthProvider.credential`).
   - Thêm `sendEmailVerification()` và `reloadUser()` để kiểm tra trạng thái xác minh email.
   - Thêm UI đổi mật khẩu & trạng thái xác minh email trong `ProfileScreen`.

## Verification
- Review từng rule trong `firestore.rules` đối chiếu với luồng `FirestoreService`.
- Chạy `flutter analyze` và `flutter test` đảm bảo `AuthProvider` & `FakeAuthService` vẫn tương thích.
