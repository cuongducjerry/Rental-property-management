# SmartTro – Ứng dụng quản lý nhà trọ (PRM393 Project)

Ứng dụng Flutter giúp **chủ trọ** quản lý phòng, lập hóa đơn điện nước, thu tiền và xử lý sự cố;
**người thuê** xem hóa đơn, báo đã chuyển khoản, báo hỏng hóc và nhắn tin với chủ trọ.

- **State management:** Provider (`ChangeNotifier` + `ChangeNotifierProxyProvider`)
- **Database:** Firebase Authentication + Cloud Firestore (realtime, có cache offline)
- **Local storage:** SharedPreferences (ghi nhớ email, chế độ tối)
- **Notification:** flutter_local_notifications (hiện thông báo hệ thống khi có hóa đơn, thanh toán, sự cố, tin nhắn)
- **Bản đồ:** flutter_map + OpenStreetMap (không cần API key)
- **Test:** unit test (`test/unit/`) + widget test (`test/widget_test.dart`)

---

## 1. Yêu cầu

| Công cụ | Ghi chú |
|---|---|
| Flutter SDK (stable) | Khuyến nghị ≥ 3.38. Kiểm tra: `flutter --version` |
| Android Studio + Android SDK | Có máy ảo Android API 33+ hoặc điện thoại thật |
| Node.js | Để cài Firebase CLI |
| Tài khoản Google | Để tạo project Firebase (gói Spark miễn phí là đủ) |

---

## 2. Cài đặt và chạy (làm lần lượt)

Mở terminal **trong thư mục `smart_tro`** (thư mục chứa `pubspec.yaml`).

### Bước 1 – Sinh thư mục Android/iOS

Source code chỉ gồm `lib/`, `test/`, `pubspec.yaml`... Lệnh dưới tạo thêm phần native
(không ghi đè code có sẵn):

```bash
flutter create . --org com.prm393 --project-name smart_tro --platforms android,ios
flutter pub get
```

### Bước 2 – Cấu hình Android tự động

```bash
dart run tool/setup_android.dart
```

Script bật *core library desugaring* (bắt buộc với `flutter_local_notifications`),
đặt `minSdk` ≥ 24, thêm quyền `INTERNET` và đổi tên app thành **SmartTro**.

<details>
<summary>Nếu script báo lỗi – sửa tay</summary>

`android/app/build.gradle.kts`:

```kotlin
android {
    compileOptions {
        isCoreLibraryDesugaringEnabled = true   // thêm dòng này
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    defaultConfig {
        minSdk = maxOf(flutter.minSdkVersion, 24)  // sửa dòng này
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
```

`android/app/src/main/AndroidManifest.xml` – thêm ngay dưới thẻ `<manifest ...>`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```
</details>

### Bước 3 – Tạo project Firebase

1. Vào <https://console.firebase.google.com> → **Add project** (tắt Google Analytics cũng được).
2. **Build → Authentication → Get started → Sign-in method →** bật **Email/Password**.
3. **Build → Firestore Database → Create database** → chọn vùng `asia-southeast1` → *Start in production mode*.
4. Tab **Rules** → xóa nội dung cũ, dán toàn bộ file [`firestore.rules`](firestore.rules) → **Publish**.

> Ứng dụng chỉ dùng truy vấn `where ==` và sắp xếp phía client nên **không cần tạo Composite Index**.

### Bước 4 – Kết nối app với Firebase (FlutterFire CLI)

```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android,ios
```

Chọn project vừa tạo. Lệnh này sinh ra `lib/firebase_options.dart`,
`android/app/google-services.json` và tự thêm plugin Google Services vào Gradle.

> Nếu báo `flutterfire: command not found`, thêm `%LOCALAPPDATA%\Pub\Cache\bin` (Windows)
> hoặc `$HOME/.pub-cache/bin` (macOS/Linux) vào biến PATH rồi mở lại terminal.

### Bước 5 – Chạy

```bash
flutter run
```

### Bước 6 – Chạy test

```bash
flutter test
```

### Bước 7 – Build bản Release (yêu cầu của đề)

```bash
flutter build apk --release
# File APK: build/app/outputs/flutter-apk/app-release.apk

flutter run --release        # chạy release trên máy để chụp minh chứng
```

---

## 3. Kịch bản demo gợi ý (15 phút)

Dùng **2 máy ảo** (hoặc 1 máy ảo + 1 điện thoại) để thấy dữ liệu realtime và thông báo.

1. **Máy A – Đăng ký Chủ trọ** → Tài khoản › *Nhà trọ & bảng giá*: nhập giá điện/nước/dịch vụ,
   tài khoản ngân hàng, chạm bản đồ để chọn vị trí.
2. **Máy A – Thêm phòng** P101, P102 (nhập chỉ số công tơ ban đầu) → mở P101 → *Sao chép* mã mời.
3. **Máy B – Đăng ký Người thuê** → nhập mã mời → vào phòng (máy A nhận thông báo "Có người thuê mới").
4. **Máy A – Lập hóa đơn** cho P101: nhập chỉ số mới, xem trước tổng tiền → gửi
   (máy B hiện notification "Hóa đơn tháng ...").
5. **Máy B** mở hóa đơn → *Tôi đã chuyển khoản* → **Máy A** *Xác nhận đã nhận tiền*.
6. **Máy B – Báo sự cố** "Vòi nước rò rỉ" mức Khẩn cấp → **Máy A** cập nhật *Đang xử lý* + phản hồi.
7. Nhắn tin hai chiều giữa chủ trọ và người thuê.
8. Xem **Dashboard**: tỷ lệ lấp đầy, doanh thu, việc cần làm, biểu đồ 6 tháng; bật chế độ tối.
9. Chạy `flutter test` để trình bày kết quả test; mở bản `--release` để chứng minh build release.

---

## 4. Cấu trúc thư mục

```
lib/
├── main.dart                 # Khởi tạo Firebase, notification, settings
├── app.dart                  # MultiProvider + MaterialApp + AuthGate (điều hướng theo vai trò)
├── core/                     # Hằng số, theme, định dạng tiền/ngày, validator form
├── models/                   # AppUser, Room, Invoice, IssueReport, AppNotification, ChatMessage
├── services/                 # Tầng dữ liệu: Firebase Auth, Firestore, notification, prefs,
│                             #   InvoiceCalculator (logic tính tiền), InviteCode
├── providers/                # State management (Provider): Auth, Room, Invoice, Issue,
│                             #   Notification, Settings
├── widgets/                  # Widget dùng lại: StatCard, StatusChip, InvoiceBreakdownView, HouseMap...
└── screens/
    ├── auth/                 # Đăng nhập, đăng ký
    ├── landlord/             # Dashboard, phòng, form phòng, chi tiết phòng, lập hóa đơn, cài đặt
    ├── tenant/               # Phòng của tôi, nhập mã phòng, báo sự cố
    └── common/               # Hóa đơn, chi tiết hóa đơn, sự cố, thông báo, chat, bản đồ, tài khoản
test/
├── unit/                     # Tính tiền, validator, formatter, model
└── widget_test.dart          # Form đăng nhập, điều hướng AuthGate, bảng hóa đơn
tool/setup_android.dart       # Script cấu hình Android
firestore.rules               # Security Rules
```

## 5. Cơ sở dữ liệu (Cloud Firestore)

| Collection | Khóa chính | Trường chính |
|---|---|---|
| `users` | uid (Firebase Auth) | name, email, phone, role (`landlord`/`tenant`), landlordId, roomId, houseName, address, latitude, longitude, electricPrice, waterPrice, serviceFee, bankInfo |
| `rooms` | auto id | landlordId, name, floor, area, price, maxPeople, status, tenantId, tenantName, tenantPhone, inviteCode, electricIndex, waterIndex, note |
| `invoices` | `{roomId}_{yyyy-MM}` | landlordId, tenantId, roomId, month, roomPrice, electricOld/New/Price, waterOld/New/Price, serviceFee, otherFee, total, status (`unpaid`/`pending`/`paid`), dueDate, paidAt |
| `issues` | auto id | landlordId, tenantId, roomId, title, description, priority, status, landlordNote |
| `notifications` | auto id | userId, title, body, type, read, createdAt |
| `chats/{landlordId_tenantId}/messages` | auto id | senderId, text, createdAt |

## 6. Lỗi thường gặp

| Lỗi | Cách xử lý |
|---|---|
| `Target of URI doesn't exist: 'firebase_options.dart'` | Chưa chạy `flutterfire configure` (Bước 4) |
| `[cloud_firestore/permission-denied]` | Chưa Publish `firestore.rules` (Bước 3.4) |
| `requires core library desugaring to be enabled` | Chạy lại Bước 2 |
| `minSdkVersion ... cannot be smaller than ...` | Sửa `minSdk` trong `android/app/build.gradle.kts` thành 24 |
| `requires compileSdk 37` (hoặc 36) | Sửa `compileSdk = 37` trong `android/app/build.gradle.kts` |
| Không hiện thông báo | Cho phép quyền thông báo khi app hỏi (Android 13+) |
| Bản đồ trắng trong bản release | Thiếu quyền INTERNET – chạy lại Bước 2 |
