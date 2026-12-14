# 📱 TÀI LIỆU THUYẾT TRÌNH ĐỒ ÁN: SMARTRO – ỨNG DỤNG QUẢN LÝ NHÀ TRỌ

---

## 1. TỔNG QUAN DỰ ÁN & MỤC TIÊU
- **Tên ứng dụng:** SmartTro (Quản lý nhà trọ thông minh cho Chủ trọ & Người thuê).
- **Công nghệ cốt lõi:** Flutter, Dart, Firebase (Auth + Firestore), Provider, VietQR & SePay API.
- **Mục tiêu:** Giải quyết bài toán quản lý phòng trọ thủ công, tính tiền điện nước tự động, tạo mã mời gia nhập phòng, báo cáo sự cố và thanh toán qua mã QR ngân hàng tự động (Realtime).

---

## 2. DANH SÁCH CÔNG NGHỆ SỬ DỤNG & CÁCH CẤU HÌNH

| Thành phần | Công nghệ / Thư viện | Vai trò trong dự án | Cách cấu hình / Khai báo (`pubspec.yaml`) |
|---|---|---|---|
| **Framework** | **Flutter & Dart** (SDK ≥ 3.8.0) | Xây dựng giao diện đa nền tảng (Android, iOS, Web). | `environment: sdk: '>=3.8.0 <4.0.0'` |
| **Giao diện** | **Material 3** | Hệ thống thiết kế hiện đại, hỗ trợ Dark/Light Theme. | `flutter: uses-material-design: true` |
| **Quản lý trạng thái** | **Provider (`provider: ^6.1.5`)** | Chia sẻ state toàn cục (`ChangeNotifier`, `ProxyProvider`). | `provider: ^6.1.5` |
| **Xác thực** | **Firebase Auth (`firebase_auth`)** | Đăng ký, đăng nhập tài khoản bằng Email/Password. | `firebase_auth: ...` |
| **Cơ sở dữ liệu** | **Cloud Firestore (`cloud_firestore`)** | Lưu trữ NoSQL thời gian thực (Realtime, Offline Cache). | `cloud_firestore: ...` |
| **Lưu trữ cục bộ** | **SharedPreferences** | Lưu email đã ghi nhớ, chế độ giao diện Sáng/Tối. | `shared_preferences: ...` |
| **Thanh toán QR** | **VietQR API & SePay API** | Sinh mã QR động, tự động kiểm tra giao dịch ngân hàng. | `http: ^1.6.0` |
| **Bản đồ** | **flutter_map & latlong2** | Hiển thị bản đồ OpenStreetMap (không cần API key). | `flutter_map: ...`, `latlong2: ...` |
| **Thông báo** | **flutter_local_notifications** | Hiển thị thông báo hệ thống (hóa đơn, sự cố, thanh toán). | `flutter_local_notifications: ...` |
| **Kiểm thử** | **Flutter Test (`flutter_test`)** | Unit test logic tính tiền, validator, widget test giao diện. | `dev_dependencies: flutter_test:` |

---

## 3. CẤU TRÚC KIẾN TRÚC THƯ MỤC (CLEAN ARCHITECTURE / MVC)

```
lib/
├── main.dart                 # Khởi tạo Firebase, thông báo, settings
├── app.dart                  # MultiProvider + MaterialApp + AuthGate (Điều hướng phân quyền)
├── core/                     # Hằng số, Theme sáng/tối, Format tiền tệ/ngày tháng, Validator form
├── models/                   # Data Models: AppUser, Room, Invoice, IssueReport, AppNotification, Contract
├── services/                 # Tầng Data & API: FirebaseAuthService, FirestoreService, SepayService, VietQrService
├── providers/                # Tầng State Management (Provider): AuthProvider, RoomProvider, InvoiceProvider...
├── widgets/                  # Thành phần dùng lại: StatCard, StatusChip, InvoiceBreakdownView, HouseMap...
└── screens/
    ├── auth/                 # Màn hình Đăng nhập, Đăng ký
    ├── landlord/             # Dashboard chủ trọ, Quản lý phòng, Lập hóa đơn, Cài đặt VietQR & Bảng giá
    ├── tenant/               # Phòng của tôi, Nhập mã phòng, Báo cáo sự cố
    └── common/               # Chi tiết hóa đơn, Chat, Bản đồ, Thông báo, Tài khoản
```

---

## 4. LUỒNG CHẠY VÀ XỬ LÝ (EXECUTION FLOWS)

### 4.1. Luồng Xác thực & Phân quyền (AuthGate Flow)
1. **Khởi động App (`main.dart`)**:
   - Khởi tạo `WidgetsFlutterBinding`, kết nối `Firebase.initializeApp()`, khởi tạo thông báo cục bộ và đọc `SharedPreferences`.
   - Gọi `runApp()` truyền vào các Service và Provider.
2. **Kiểm tra đăng nhập (`AuthGate` trong `app.dart`)**:
   - Nếu `isInitializing`: Hiển thị màn hình Splash.
   - Nếu chưa đăng nhập (`!isLoggedIn`): Điều hướng đến `LoginScreen`.
   - Nếu đã đăng nhập: Dựa vào vai trò (`user.role`):
     - Nếu là **Chủ trọ (`isLandlord`)**: Vào `LandlordShell` (Dashboard quản lý).
     - Nếu là **Người thuê (`isTenant`)**:
       - Kiểm tra `user.hasRoom`: Nếu chưa có phòng (`!hasRoom`), ép buộc vào `JoinRoomScreen` (Nhập mã mời 6 ký tự). Nếu đã có phòng, vào `TenantShell`.

### 4.2. Luồng Lập hóa đơn & Thanh toán tự động qua SePay / VietQR
1. **Chủ trọ cấu hình Ngân hàng**:
   - Chủ trọ vào Cài đặt ➔ Nhập thông tin Ngân hàng, Số tài khoản, Tên chủ tài khoản và **SePay API Token** (lấy từ sepay.vn).
2. **Chủ trọ lập hóa đơn (`InvoiceFormScreen`)**:
   - Chủ trọ chọn phòng, nhập chỉ số điện/nước mới.
   - Hệ thống tự động tính toán tổng tiền dựa trên bảng giá (`electricPrice`, `waterPrice`, `serviceFee`, `roomPrice`).
   - Ghi hóa đơn lên Firestore và gửi thông báo tới người thuê.
3. **Người thuê thanh toán (`InvoiceDetailScreen`)**:
   - Người thuê mở hóa đơn ➔ App tự động sinh **Mã VietQR động** chứa chính xác số tiền và nội dung chuyển khoản (VD: `P101 2026-12`).
   - Người thuê quét QR chuyển khoản qua app ngân hàng.
   - **Tự động hóa hoàn toàn (SePay Auto-Polling)**: App ngầm gọi API SePay (`https://my.sepay.co/userapi/transactions/list`). Khi tiền về tài khoản ngân hàng chủ trọ, SePay ghi nhận và app tự động chuyển trạng thái hóa đơn thành **"Đã thanh toán thành công"** trong tích tắc mà không cần bất kỳ thao tác bấm nút xác nhận thủ công nào!

---

## 5. BẢO MẬT & PHÂN QUYỀN (FIREBASE SECURITY RULES)
Dự án áp dụng **Firestore Security Rules** (`firestore.rules`) để bảo mật dữ liệu:
- Mọi thao tác đọc/ghi đều yêu cầu người dùng phải đăng nhập (`signedIn()`).
- Chủ trọ chỉ được quản lý phòng, hóa đơn, sự cố thuộc nhà trọ của chính mình (`landlordId == request.auth.uid`).
- Người thuê chỉ được xem hóa đơn, sự cố, phòng của chính họ đang sinh sống.
