---
phase: 3
title: "Multi-Tenant Room & Bảo vệ Mã mời"
status: pending
priority: P1
effort: "6h"
dependencies: [1, 2]
---

# Phase 3: Multi-Tenant Room & Bảo vệ Mã mời

## Goal
Cho phép nhiều tài khoản người thuê nhập mã mời vào cùng 1 phòng theo đúng giới hạn `maxPeople` (vd `maxPeople = 2` → tối đa 2 người nhập mã) và bảo vệ mã mời qua `invite_codes/{code}`.

## Files to Create / Modify
- Modify: `lib/models/room.dart` (thêm `tenantIds: List<String>`, `tenants: List<RoomTenantSummary>`, tương thích ngược `tenantId`)
- Modify: `lib/models/invoice.dart` (thêm `tenantIds: List<String>`)
- Modify: `lib/services/firestore_service.dart`
- Modify: `lib/providers/room_provider.dart`
- Modify: `lib/providers/invoice_provider.dart`
- Modify: `lib/screens/landlord/room_detail_screen.dart`
- Modify: `lib/screens/tenant/my_room_screen.dart`

## Tasks & Steps

1. **Nâng cấp Model `Room` & `Invoice`:**
   - `Room`: thêm `tenantIds` (`List<String>`) và `tenants` (`List<Map<String, String>>` gồm `uid`, `name`, `phone`). Getter: `occupiedSlots => tenantIds.length`, `hasVacancy => status != RoomStatus.maintenance && tenantIds.length < maxPeople`, `isFull => tenantIds.length >= maxPeople`. Khi `fromMap` đọc dữ liệu cũ chưa có `tenantIds`, tự fallback `[tenantId]` nếu `tenantId != null`.
   - `Invoice`: thêm `tenantIds` (`List<String>`), khi tạo hóa đơn tự gán `room.tenantIds` để tất cả thành viên đã vào phòng đều xem được hóa đơn của phòng.
2. **Đồng bộ `invite_codes/{code}` trong `FirestoreService`:**
   - `addRoom`: ghi `rooms/{id}` + `invite_codes/{code}` (`{roomId, landlordId, maxPeople, currentCount: 0, status: 'vacant'}`).
   - `updateRoom`: nếu `maxPeople` hoặc `status` đổi, cập nhật tương ứng trên `invite_codes/{room.inviteCode}`.
   - `regenerateInviteCode`: xóa `invite_codes/{oldCode}`, tạo `invite_codes/{newCode}` với `currentCount: room.tenantIds.length`.
   - `deleteRoom`: xóa `rooms/{id}` + `invite_codes/{room.inviteCode}`.
3. **Nâng cấp `joinRoom` & `checkoutTenant`:**
   - `joinRoom`: đọc `invite_codes/{normalizedCode}` (dùng `doc().get()`, không query `rooms`!). Chạy Transaction đọc `rooms/{roomId}`: kiểm tra `status != 'maintenance'`, `!tenantIds.contains(tenant.uid)`, `tenantIds.length < maxPeople`. Thêm `tenant.uid` vào `tenantIds`, cập nhật `tenants`, gán `tenantId` nếu đang null, tăng `invite_codes/{code}.currentCount`, cập nhật `users/{tenant.uid}`.
   - `checkoutTenant(Room room, {String? specificTenantId})`: hỗ trợ trả phòng 1 thành viên (nếu còn người khác thì giữ `occupied`, cập nhật `currentCount`) hoặc trả toàn bộ phòng (reset `tenantIds: []`, `tenantId: null`, `status: vacant`, đổi mã mời mới).
4. **Cập nhật UI `RoomDetailScreen` & `MyRoomScreen`:**
   - `RoomDetailScreen`: hiển thị danh sách tài khoản đã nhập mã vào phòng (`N / maxPeople` người), nút trả phòng từng người hoặc trả cả phòng, và vẫn hiển thị mã mời khi `room.hasVacancy` (chưa đủ `maxPeople`).
   - `InvoiceProvider`: người thuê truy vấn `where('tenantIds', arrayContains: user.uid)` (hoặc fallback `tenantId`).

## Verification
- Unit test `Room` (`hasVacancy`, `isFull`, `fromMap` dữ liệu cũ/mới) và `Invoice` (`tenantIds`).
- Test luồng thực tế: tạo phòng `maxPeople = 2` → người thuê 1 nhập mã thành công → người thuê 2 nhập mã thành công → người thuê 3 nhập mã bị từ chối.
