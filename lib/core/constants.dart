/// Cac hang so dung chung trong toan bo ung dung.
library;

/// Ten cac collection tren Cloud Firestore.
class Collections {
  Collections._();

  static const users = 'users';
  static const rooms = 'rooms';
  static const invoices = 'invoices';
  static const issues = 'issues';
  static const notifications = 'notifications';
  static const chats = 'chats';
  static const messages = 'messages';
}

/// Vai tro nguoi dung.
class UserRole {
  UserRole._();

  static const landlord = 'landlord'; // Chu tro
  static const tenant = 'tenant'; // Nguoi thue

  static String label(String role) =>
      role == landlord ? 'Chủ trọ' : 'Người thuê';
}

/// Trang thai phong.
class RoomStatus {
  RoomStatus._();

  static const vacant = 'vacant'; // Con trong
  static const occupied = 'occupied'; // Dang cho thue
  static const maintenance = 'maintenance'; // Dang sua chua

  static const all = [vacant, occupied, maintenance];

  static String label(String status) {
    switch (status) {
      case occupied:
        return 'Đang thuê';
      case maintenance:
        return 'Đang sửa chữa';
      default:
        return 'Còn trống';
    }
  }
}

/// Trang thai hoa don.
class InvoiceStatus {
  InvoiceStatus._();

  static const unpaid = 'unpaid'; // Chua thanh toan
  static const pending = 'pending'; // Nguoi thue bao da chuyen khoan, cho xac nhan
  static const paid = 'paid'; // Chu tro da xac nhan thu tien

  static const all = [unpaid, pending, paid];

  static String label(String status) {
    switch (status) {
      case pending:
        return 'Chờ xác nhận';
      case paid:
        return 'Đã thanh toán';
      default:
        return 'Chưa thanh toán';
    }
  }
}

/// Trang thai su co (bao hong).
class IssueStatus {
  IssueStatus._();

  static const pending = 'pending'; // Moi gui
  static const processing = 'processing'; // Dang xu ly
  static const done = 'done'; // Da xu ly xong

  static const all = [pending, processing, done];

  static String label(String status) {
    switch (status) {
      case processing:
        return 'Đang xử lý';
      case done:
        return 'Đã xong';
      default:
        return 'Chờ xử lý';
    }
  }
}

/// Muc do uu tien cua su co.
class IssuePriority {
  IssuePriority._();

  static const low = 'low';
  static const medium = 'medium';
  static const high = 'high';

  static const all = [low, medium, high];

  static String label(String priority) {
    switch (priority) {
      case high:
        return 'Khẩn cấp';
      case medium:
        return 'Bình thường';
      default:
        return 'Không gấp';
    }
  }
}

/// Loai thong bao trong ung dung.
class NotificationType {
  NotificationType._();

  static const invoice = 'invoice';
  static const payment = 'payment';
  static const issue = 'issue';
  static const room = 'room';
  static const chat = 'chat';
}

/// Gia tri mac dinh khi chu tro chua cai dat bang gia.
class Defaults {
  Defaults._();

  static const electricPrice = 3500; // VND / kWh
  static const waterPrice = 20000; // VND / m3
  static const serviceFee = 100000; // VND / thang (rac, wifi...)

  /// Toa do mac dinh cua ban do (Ha Noi) khi chu tro chua chon vi tri.
  static const mapLatitude = 21.0285;
  static const mapLongitude = 105.8542;
}
