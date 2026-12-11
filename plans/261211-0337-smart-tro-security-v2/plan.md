---
title: "smart-tro-security-v2"
description: "Siết chặt bảo mật Firestore Rules, chống trùng Email/SĐT, hỗ trợ nhiều người thuê vào cùng 1 phòng theo maxPeople và bảo vệ mã mời."
status: pending
priority: P1
effort: "2d"
tags: [security, firestore-rules, validation, multi-tenant, invite-code]
created: 2026-12-11
---

# SmartTro Security & Multi-Tenant Plan

## Overview

Khắc phục triệt để các lỗ hổng phân quyền trên Firestore Rules, bổ sung kiểm tra trùng Email/SĐT (`phone_index`), bảo vệ mã mời (`invite_codes`) không bị quét/crawl, và nâng cấp `Room` hỗ trợ nhiều người thuê nhập mã vào cùng phòng theo đúng giới hạn `maxPeople`.

## Goals

| # | Goal | Priority |
|---|------|----------|
| 1 | Rà soát & siết chặt toàn bộ `firestore.rules` (tách `get`/`list`/`create`/`update`/`delete`, cấm đọc chéo) | P1 |
| 2 | Chống trùng Email & SĐT khi đăng ký và đổi SĐT (`phone_index/{phone}`) | P1 |
| 3 | Hỗ trợ tối đa `maxPeople` người thuê nhập mã vào cùng 1 phòng & bảo vệ `invite_codes/{code}` | P1 |
| 4 | Kiểm thử đơn vị, widget và ma trận kiểm thử bảo mật đầy đủ | P1 |

## Phases

| # | Phase | Status |
|---|-------|--------|
| 1 | [Phase 1: Rà soát & Siết chặt Firestore Rules](./phase-01-start.md) | Pending |
| 2 | [Phase 2: Chống trùng Email/SĐT & Auth](./phase-02-duplicate-phone-and-auth.md) | Pending |
| 3 | [Phase 3: Multi-Tenant Room & Bảo vệ Mã mời](./phase-03-multi-tenant-invite-codes.md) | Pending |
| 4 | [Phase 4: Kiểm thử Bảo mật & Nghiệp vụ](./phase-04-testing-and-verification.md) | Pending |

## Success Criteria

- [ ] `flutter analyze` không có lỗi.
- [ ] `flutter test` pass toàn bộ unit & widget tests (bao gồm test `Room.tenantIds`, `maxPeople`, `phone_index`, `invite_codes`).
- [ ] Người ngoài không thể `list` `rooms`, `invite_codes`, `phone_index`; phòng `maxPeople = 2` chỉ cho tối đa 2 tài khoản nhập mã vào phòng.

<!-- slug: smart-tro-security-v2 -->
