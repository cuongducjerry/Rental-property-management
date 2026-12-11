---
title: "smart-tro-upgrade"
description: "Nâng cấp SmartTro: siết chặt bảo mật & validation, thanh toán VietQR & hóa đơn hàng loạt, quản lý cư dân & hợp đồng, thông báo nhắc hạn trên thiết bị, ảnh sự cố (100% Firebase Spark miễn phí)."
status: pending
priority: P1
effort: "5d"
tags: [flutter, firebase, security, vietqr, contracts, notifications]
created: 2026-12-11
---

# SmartTro Upgrade Plan

## Overview

Nâng cấp toàn diện ứng dụng SmartTro trên nền tảng **Firebase Spark (miễn phí)** theo 5 trụ cột: Bảo mật (`firestore.rules` + Auth), Validation nghiệp vụ, Thanh toán & Hóa đơn thông minh (VietQR động, lập hàng loạt, xuất hóa đơn), Quản lý cư dân & Hợp đồng, Thông báo nhắc hạn về máy + Ảnh sự cố, kèm kế hoạch kiểm thử chi tiết.

## Goals

| # | Goal | Priority |
|---|------|----------|
| 1 | Siết chặt Firestore Security Rules & xác thực tài khoản (chống leo thang quyền, cô lập nhà trọ) | P1 |
| 2 | Chuẩn hóa Validation hai lớp & ràng buộc nghiệp vụ phòng/hóa đơn/trả phòng | P1 |
| 3 | Thanh toán VietQR động, lập hóa đơn hàng loạt, sửa & xuất/chia sẻ hóa đơn | P1 |
| 4 | Quản lý Hợp đồng thuê phòng, tiền cọc & Thành viên ở cùng phòng (CCCD) | P1 |
| 5 | Thông báo nhắc hạn trên thiết bị (scheduled local noti) & đính kèm ảnh sự cố (Base64 nén) | P2 |
| 6 | Kiểm thử đơn vị, widget, kiểm tra rules & kịch bản E2E đầy đủ | P1 |

## Phases

| # | Phase | Status |
|---|-------|--------|
| 1 | [Phase 1: Bảo mật Rules & Xác thực](./phase-01-start.md) | Pending |
| 2 | [Phase 2: Validation & Toàn vẹn nghiệp vụ](./phase-02-validation-and-integrity.md) | Pending |
| 3 | [Phase 3: Thanh toán VietQR & Hóa đơn thông minh](./phase-03-payments-and-invoices.md) | Pending |
| 4 | [Phase 4: Quản lý Cư dân & Hợp đồng](./phase-04-contracts-and-residents.md) | Pending |
| 5 | [Phase 5: Thông báo thiết bị & Ảnh sự cố](./phase-05-notifications-and-issue-photos.md) | Pending |
| 6 | [Phase 6: Kiểm thử & Xác minh chi tiết](./phase-06-testing-and-verification.md) | Pending |

## Dependencies

- `flutter_local_notifications` + `timezone` (đặt lịch thông báo cục bộ trên máy).
- `image_picker` + `flutter_image_compress` (hoặc `image`) để chọn & nén ảnh sự cố `< 150KB` lưu Base64 trên Firestore Spark.
- `share_plus` + `path_provider` (chia sẻ ảnh hóa đơn chụp từ `RepaintBoundary` hoặc PDF).

## Success Criteria

- [ ] `flutter analyze` không có lỗi/warning mới.
- [ ] `flutter test` pass 100% unit tests và widget tests (bao gồm test cho validators, VietQR, contract, batch invoice, notification scheduler).
- [ ] `firestore.rules` chặn thành công toàn bộ ca kiểm thử leo thang quyền, đọc chéo nhà trọ, đảo trạng thái hóa đơn và spam thông báo.

<!-- slug: smart-tro-upgrade -->
