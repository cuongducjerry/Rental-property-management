---
phase: 1
title: "Rà soát & Siết chặt Firestore Rules"
status: pending
priority: P1
effort: "4h"
dependencies: []
---

# Phase 1: Rà soát & Siết chặt Firestore Rules

## Goal
Viết lại và rà soát toàn bộ `firestore.rules` theo nguyên tắc tối thiểu đặc quyền: tách rõ `get`/`list`/`create`/`update`/`delete`, chặn rò rỉ dữ liệu liên nhà trọ, chặn quét danh sách SĐT/mã mời, và bảo vệ giới hạn `maxPeople` ở tầng server rules.

## Files to Create / Modify
- Modify: `firestore.rules`

## Tasks & Steps

1. **Thêm rules cho `phone_index/{phone}`:**
   - `allow get: if true;` (chỉ kiểm tra tồn tại 1 SĐT cụ thể), **`allow list: if false;`** (cấm liệt kê).
   - `allow create: if isMe(request.resource.data.uid) && !exists(/databases/$(database)/documents/phone_index/$(phone));`
   - `allow delete: if isMe(resource.data.uid);`
   - `allow update: if false;`
2. **Thêm rules cho `invite_codes/{code}`:**
   - `allow get: if signedIn();` (chỉ tra cứu đúng mã 6 ký tự), **`allow list: if false;`** (cấm crawl mã mời).
   - `allow create, delete: if signedIn() && (request.resource.data.landlordId == request.auth.uid || resource.data.landlordId == request.auth.uid);` (tách riêng `create` và `delete` để không lỗi null).
   - `allow update`: chủ trọ sở hữu, HOẶC người thuê chưa có phòng tăng `currentCount` đúng `+1` khi `currentCount < maxPeople` và `status != 'maintenance'`.
3. **Siết `rooms/{roomId}`:**
   - `allow read: if signedIn() && (resource.data.landlordId == request.auth.uid || resource.data.tenantId == request.auth.uid || request.auth.uid in resource.data.tenantIds);` (cấm hoàn toàn người ngoài đọc/list `rooms`).
   - `allow update` cho người thuê vào phòng: kiểm tra `currentUser().roomId == null`, `resource.data.status != 'maintenance'`, `resource.data.tenantIds.size() < resource.data.maxPeople`, `request.resource.data.tenantIds.hasAll(resource.data.tenantIds)`, `request.resource.data.tenantIds.size() == resource.data.tenantIds.size() + 1`, `request.auth.uid in request.resource.data.tenantIds`, và `request.resource.data.status == 'occupied'`.
4. **Rà soát `users`, `invoices`, `issues`, `contracts`, `residents`, `notifications`, `chats`:**
   - `invoices`: `allow read` hỗ trợ `request.auth.uid in resource.data.tenantIds || resource.data.tenantId == request.auth.uid`; `allow update` (tenant) chỉ cho `unpaid -> pending`.
   - `residents`: `allow read` hỗ trợ cùng `roomId` của `currentUser()` hoặc `landlordId == uid`; tách riêng `create`/`update`/`delete`.
   - `users`: khóa `role`, `email`, `createdAt`; người thuê tự gắn `roomId`/`landlordId` chỉ khi `resource.data.roomId == null`.

## Verification
- Kiểm tra cú pháp toàn bộ `firestore.rules`, không có rule gộp dùng chung `resource` và `request.resource`.
