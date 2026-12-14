library;

class Collections {
  Collections._();

  static const users = 'users';
  static const phoneIndex = 'phone_index';
  static const inviteCodes = 'invite_codes';
  static const rooms = 'rooms';
  static const invoices = 'invoices';
  static const issues = 'issues';
  static const contracts = 'contracts';
  static const residents = 'residents';
  static const notifications = 'notifications';
  static const chats = 'chats';
  static const messages = 'messages';
  static const cashflow = 'cashflow';
  static const houseRules = 'house_rules';
  static const maintenances = 'maintenances';
}

class UserRole {
  UserRole._();

  static const landlord = 'landlord';
  static const tenant = 'tenant';
  static const admin = 'admin';

  static String label(String role) {
    switch (role) {
      case landlord:
        return 'Chủ trọ';
      case admin:
        return 'Quản trị viên';
      default:
        return 'Người thuê';
    }
  }
}

class RoomStatus {
  RoomStatus._();

  static const vacant = 'vacant';
  static const occupied = 'occupied';
  static const maintenance = 'maintenance';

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

class InvoiceStatus {
  InvoiceStatus._();

  static const unpaid = 'unpaid';
  static const pending = 'pending';
  static const paid = 'paid';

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

class IssueStatus {
  IssueStatus._();

  static const pending = 'pending';
  static const processing = 'processing';
  static const done = 'done';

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

class ContractStatus {
  ContractStatus._();

  static const active = 'active';
  static const ended = 'ended';

  static const all = [active, ended];

  static String label(String status) =>
      status == ended ? 'Đã kết thúc' : 'Đang hiệu lực';
}

class NotificationType {
  NotificationType._();

  static const invoice = 'invoice';
  static const payment = 'payment';
  static const issue = 'issue';
  static const room = 'room';
  static const chat = 'chat';
  static const contract = 'contract';
  static const maintenance = 'maintenance';
}

class WaterBillingType {
  WaterBillingType._();

  static const meter = 'meter';
  static const fixedPerRoom = 'fixed_room';
  static const fixedPerPerson = 'fixed_person';

  static const all = [meter, fixedPerRoom, fixedPerPerson];

  static String label(String type) {
    switch (type) {
      case fixedPerRoom:
        return 'Cố định theo phòng';
      case fixedPerPerson:
        return 'Cố định theo người';
      default:
        return 'Tính theo khối (m³)';
    }
  }

  static String unitSuffix(String type) {
    switch (type) {
      case fixedPerRoom:
        return '/phòng/tháng';
      case fixedPerPerson:
        return '/người/tháng';
      default:
        return '/m³';
    }
  }
}

class ServiceBillingType {
  ServiceBillingType._();

  static const perRoom = 'per_room';
  static const perPerson = 'per_person';

  static const all = [perRoom, perPerson];

  static String label(String type) =>
      type == perPerson ? 'Tính theo đầu người' : 'Cố định theo phòng';

  static String unitSuffix(String type) =>
      type == perPerson ? '/người/tháng' : '/phòng/tháng';
}

class CashflowType {
  CashflowType._();

  static const income = 'income';
  static const expense = 'expense';

  static const all = [income, expense];

  static String label(String type) => type == income ? 'Khoản thu' : 'Khoản chi';
}

class CashflowCategory {
  CashflowCategory._();

  static const electricWater = 'electric_water';
  static const maintenance = 'maintenance';
  static const internet = 'internet';
  static const cleaning = 'cleaning';
  static const deposit = 'deposit';
  static const other = 'other';

  static const all = [
    electricWater,
    maintenance,
    internet,
    cleaning,
    deposit,
    other,
  ];

  static String label(String category) {
    switch (category) {
      case electricWater:
        return 'Điện / Nước tổng';
      case maintenance:
        return 'Sửa chữa / Bảo trì';
      case internet:
        return 'Internet / Truyền hình';
      case cleaning:
        return 'Vệ sinh / Rác';
      case deposit:
        return 'Tiền cọc / Hoàn cọc';
      default:
        return 'Khác';
    }
  }
}

class MaintenanceStatus {
  MaintenanceStatus._();

  static const scheduled = 'scheduled';
  static const inProgress = 'in_progress';
  static const completed = 'completed';

  static const all = [scheduled, inProgress, completed];

  static String label(String status) {
    switch (status) {
      case inProgress:
        return 'Đang thực hiện';
      case completed:
        return 'Đã hoàn thành';
      default:
        return 'Dự kiến';
    }
  }
}

class ValidationBounds {
  ValidationBounds._();

  static const minPasswordLength = 8;
  static const minFloor = 1;
  static const maxFloor = 50;
  static const minArea = 5.0;
  static const maxArea = 500.0;
  static const minRoomPrice = 5000;
  static const maxRoomPrice = 10000000;
  static const minPeople = 1;
  static const maxPeople = 20;
  static const electricSpikeThreshold = 1000;
  static const waterSpikeThreshold = 100;
  static const maxIssueImages = 2;
  static const maxIssueImageBytes = 150 * 1024;
}

class VietQrBank {
  final String bin;
  final String shortName;
  final String fullName;

  const VietQrBank({
    required this.bin,
    required this.shortName,
    required this.fullName,
  });
}

class VietQrBanks {
  VietQrBanks._();

  static const supported = <VietQrBank>[
    VietQrBank(bin: '970436', shortName: 'Vietcombank', fullName: 'VCB - Vietcombank'),
    VietQrBank(bin: '970422', shortName: 'MBBank', fullName: 'MB - Quân Đội'),
    VietQrBank(bin: '970407', shortName: 'Techcombank', fullName: 'TCB - Techcombank'),
    VietQrBank(bin: '970418', shortName: 'BIDV', fullName: 'BIDV - Đầu tư & Phát triển'),
    VietQrBank(bin: '970415', shortName: 'VietinBank', fullName: 'CTG - VietinBank'),
    VietQrBank(bin: '970416', shortName: 'ACB', fullName: 'ACB - Á Châu'),
    VietQrBank(bin: '970423', shortName: 'TPBank', fullName: 'TPB - Tiên Phong'),
    VietQrBank(bin: '970432', shortName: 'VPBank', fullName: 'VPB - Việt Nam Thịnh Vượng'),
    VietQrBank(bin: '970405', shortName: 'Agribank', fullName: 'VBA - Agribank'),
    VietQrBank(bin: '970403', shortName: 'Sacombank', fullName: 'STB - Sacombank'),
  ];

  static VietQrBank? byBin(String bin) {
    for (final bank in supported) {
      if (bank.bin == bin) return bank;
    }
    return null;
  }
}

class Defaults {
  Defaults._();

  static const electricPrice = 3500;
  static const waterPrice = 20000;
  static const serviceFee = 100000;
  static const mapLatitude = 21.0285;
  static const mapLongitude = 105.8542;
}
