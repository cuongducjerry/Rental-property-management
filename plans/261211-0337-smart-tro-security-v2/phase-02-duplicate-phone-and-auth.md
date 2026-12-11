---
phase: 2
title: "Chống trùng Email/SĐT & Auth"
status: pending
priority: P1
effort: "4h"
dependencies: [1]
---

# Phase 2: Chống trùng Email/SĐT & Auth

## Goal
Đảm bảo mỗi Email và mỗi Số điện thoại chỉ đăng ký được 1 tài khoản duy nhất trên hệ thống; hỗ trợ cập nhật `phone_index` khi người dùng đổi SĐT.

## Files to Create / Modify
- Modify: `lib/core/constants.dart` (thêm `Collections.phoneIndex`, `Collections.inviteCodes`)
- Modify: `lib/services/auth_service.dart`
- Modify: `lib/providers/auth_provider.dart`
- Modify: `lib/screens/common/profile_screen.dart` (truyền `oldPhone` khi đổi SĐT)

## Tasks & Steps

1. **Cập nhật `Collections` trong `lib/core/constants.dart`:**
   - Thêm `phoneIndex = 'phone_index'` và `inviteCodes = 'invite_codes'`.
2. **Kiểm tra trùng SĐT khi đăng ký (`FirebaseAuthService.register`):**
   - Chuẩn hóa SĐT bằng `Validators.normalizePhone(phone)`.
   - Kiểm tra `_db.collection(Collections.phoneIndex).doc(normalizedPhone).get()`. Nếu `exists` → ném `AuthException('Số điện thoại này đã được đăng ký.')` trước khi tạo Auth user.
   - Sau khi `createUserWithEmailAndPassword` thành công: ghi batch gồm `users/{uid}` và `phone_index/{normalizedPhone}` (`{'uid': uid}`). Nếu ghi Firestore lỗi → xóa Auth user vừa tạo (`await cred.user?.delete()`) để không bị mồ côi tài khoản.
3. **Cập nhật `phone_index` khi đổi SĐT (`updateProfile`):**
   - Trong `FirebaseAuthService.updateProfile(uid, data)`: nếu `data` có chứa `phone` mới khác `oldPhone`, kiểm tra `phone_index/{newPhone}` chưa tồn tại rồi dùng batch xóa `phone_index/{oldPhone}` và ghi `phone_index/{newPhone}` + cập nhật `users/{uid}`.

## Verification
- Đăng ký 2 tài khoản cùng SĐT (`0912345678` và `+84912345678`) → tài khoản thứ 2 bị chặn ngay lập tức.
- Đăng ký trùng email → báo lỗi `'Email này đã được đăng ký.'`.
