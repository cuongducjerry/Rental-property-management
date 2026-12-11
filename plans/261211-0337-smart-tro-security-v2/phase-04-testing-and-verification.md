---
phase: 4
title: "Kiểm thử Bảo mật & Nghiệp vụ"
status: pending
priority: P1
effort: "2h"
dependencies: [1, 2, 3]
---

# Phase 4: Kiểm thử Bảo mật & Nghiệp vụ

## Goal
Xác minh toàn bộ ràng buộc trùng Email/SĐT, giới hạn `maxPeople` khi nhập mã mời, bảo vệ `invite_codes`, và độ ổn định của toàn bộ ứng dụng.

## Files to Create / Modify
- Modify: `test/unit/models_test.dart`
- Modify: `test/unit/vietqr_and_contract_test.dart`
- Modify: `test/widget_test.dart`

## Tasks & Steps

1. **Cập nhật & bổ sung Unit Tests:**
   - Test `Room` với `tenantIds`: phòng `maxPeople = 2` có 1 người (`hasVacancy == true`, `isFull == false`), có 2 người (`hasVacancy == false`, `isFull == true`), tương thích ngược khi chỉ có `tenantId`.
   - Test `Invoice` với `tenantIds` serialization.
   - Test `Validators.normalizePhone` & `Validators.phone` với định dạng `+84` và `0xxx`.
2. **Ma trận kiểm thử chức năng & Security Rules:**
   - [ ] Đăng ký trùng email → báo lỗi.
   - [ ] Đăng ký trùng SĐT (kể cả khác định dạng `09...` vs `+849...`) → báo lỗi.
   - [ ] Đổi SĐT trong Profile sang SĐT đã có người dùng → báo lỗi.
   - [ ] Phòng `maxPeople = 2`: người thứ 1 & thứ 2 nhập mã thành công; người thứ 3 nhập mã bị chặn cả ở UI/Service và Firestore Rules.
   - [ ] Tài khoản đang ở phòng A nhập mã phòng B → bị chặn.
   - [ ] Tài khoản người ngoài gọi `list` trên `rooms`, `invite_codes`, `phone_index` → bị `permission-denied`.

## Verification
- `flutter analyze` → 0 lỗi.
- `flutter test` → pass 100%.
