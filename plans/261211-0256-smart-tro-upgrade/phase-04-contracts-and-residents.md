---
phase: 4
title: "Quản lý Cư dân & Hợp đồng"
status: pending
priority: P1
effort: "1d"
dependencies: [1, 2]
---

# Phase 4: Quản lý Cư dân & Hợp đồng

## Goal
Bổ sung quản lý hợp đồng thuê phòng (thời hạn, tiền cọc, chu kỳ thanh toán) và quản lý danh sách thành viên ở cùng phòng (CCCD, SĐT, quan hệ) cho cả Chủ trọ và Người thuê.

## Files to Create / Modify
- Create: `lib/models/contract.dart` (`Contract` + `RoomResident`)
- Create: `lib/providers/contract_provider.dart`
- Create: `lib/screens/landlord/contract_form_screen.dart`
- Create: `lib/screens/common/contract_detail_screen.dart`
- Create: `lib/screens/common/residents_screen.dart`
- Modify: `lib/core/constants.dart` (thêm `Collections.contracts`, `Collections.residents`, `ContractStatus`)
- Modify: `lib/services/firestore_service.dart` (CRUD hợp đồng & thành viên phòng)
- Modify: `lib/app.dart` (đăng ký `ContractProvider`)
- Modify: `lib/screens/landlord/room_detail_screen.dart` (hiển thị trạng thái hợp đồng, tiền cọc, số thành viên / `maxPeople`)
- Modify: `lib/screens/landlord/dashboard_screen.dart` (cảnh báo hợp đồng sắp hết hạn trong "Việc cần làm")
- Modify: `lib/screens/tenant/my_room_screen.dart` (xem hợp đồng & thành viên phòng của mình)

## Tasks & Steps

1. **Thiết kế Model `Contract` & `RoomResident` (`lib/models/contract.dart`):**
   - `Contract`: `id`, `landlordId`, `roomId`, `roomName`, `tenantId`, `tenantName`, `startDate`, `endDate`, `depositAmount` (tiền cọc), `monthlyRent`, `paymentDueDay` (ngày hạn đóng tiền hàng tháng), `terms` (ghi chú điều khoản), `status` (`active`, `expiring`, `ended`), `createdAt`.
   - Helper: `daysRemaining`, `isExpiringSoon` (còn <= 30 ngày), `isExpired`.
   - `RoomResident`: `id`, `landlordId`, `roomId`, `tenantId`, `fullName`, `phone`, `cccd` (12 số), `relationship` (Chủ hợp đồng / Bạn ở cùng / Người thân), `createdAt`.
2. **Data Layer & Provider (`FirestoreService` + `ContractProvider`):**
   - Truy vấn đơn giản `where('landlordId', isEqualTo: ...)` hoặc `where('tenantId', isEqualTo: ...)` để **không cần Composite Index**.
   - Kiểm tra ràng buộc khi thêm thành viên: tổng số thành viên trong phòng không được vượt quá `room.maxPeople`.
   - Khi trả phòng (`checkoutTenant`), tự động kết thúc hợp đồng `active` của phòng đó (`status: 'ended'`) và dọn danh sách `residents` của phòng.
3. **Giao diện Chủ trọ & Người thuê:**
   - `ContractFormScreen`: tạo/gia hạn hợp đồng cho phòng đang có người thuê, validate `endDate > startDate`, `depositAmount >= 0`, `paymentDueDay` (`1..28`).
   - `ContractDetailScreen`: xem chi tiết hợp đồng, trạng thái tiền cọc, nút "Gia hạn" hoặc "Kết thúc hợp đồng" (chỉ chủ trọ).
   - `ResidentsScreen`: thêm/sửa/xóa thành viên ở cùng phòng (validate CCCD 12 số, SĐT hợp lệ, kiểm tra trần `maxPeople`).
   - `DashboardScreen`: thêm mục cảnh báo số hợp đồng sắp hết hạn (<= 30 ngày) trong "Việc cần làm".

## Verification
- Unit test `Contract` (`fromMap`/`toMap`, `daysRemaining`, `isExpiringSoon`) và ràng buộc `maxPeople`.
- Kiểm tra trên app: tạo hợp đồng, thêm thành viên đạt ngưỡng `maxPeople`, gia hạn hợp đồng, và trả phòng tự đóng hợp đồng.
