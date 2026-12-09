/// Logic nghiep vu tinh tien hoa don (thuan Dart, khong phu thuoc Flutter/Firebase
/// nen de dang viet Unit Test).
library;

/// Ket qua tinh tien chi tiet cua mot hoa don.
class InvoiceBreakdown {
  final int roomPrice;
  final int electricUsage; // kWh
  final int electricCost;
  final int waterUsage; // m3
  final int waterCost;
  final int serviceFee;
  final int otherFee;

  const InvoiceBreakdown({
    required this.roomPrice,
    required this.electricUsage,
    required this.electricCost,
    required this.waterUsage,
    required this.waterCost,
    required this.serviceFee,
    required this.otherFee,
  });

  /// Tong tien phai tra.
  int get total => roomPrice + electricCost + waterCost + serviceFee + otherFee;
}

class InvoiceCalculator {
  InvoiceCalculator._();

  /// Tinh tien phong theo cong thuc:
  ///
  /// Tong = Gia phong
  ///      + (Chi so dien moi - cu) x Don gia dien
  ///      + (Chi so nuoc moi - cu) x Don gia nuoc
  ///      + Phi dich vu + Phi khac
  ///
  /// Nem [ArgumentError] neu du lieu khong hop le
  /// (chi so moi nho hon chi so cu, hoac co gia tri am).
  static InvoiceBreakdown calculate({
    required int roomPrice,
    required int electricOld,
    required int electricNew,
    required int electricPrice,
    required int waterOld,
    required int waterNew,
    required int waterPrice,
    int serviceFee = 0,
    int otherFee = 0,
  }) {
    final values = {
      'roomPrice': roomPrice,
      'electricOld': electricOld,
      'electricNew': electricNew,
      'electricPrice': electricPrice,
      'waterOld': waterOld,
      'waterNew': waterNew,
      'waterPrice': waterPrice,
      'serviceFee': serviceFee,
      'otherFee': otherFee,
    };
    for (final entry in values.entries) {
      if (entry.value < 0) {
        throw ArgumentError.value(entry.value, entry.key, 'Không được âm');
      }
    }
    if (electricNew < electricOld) {
      throw ArgumentError('Chỉ số điện mới ($electricNew) nhỏ hơn chỉ số cũ ($electricOld)');
    }
    if (waterNew < waterOld) {
      throw ArgumentError('Chỉ số nước mới ($waterNew) nhỏ hơn chỉ số cũ ($waterOld)');
    }

    final electricUsage = electricNew - electricOld;
    final waterUsage = waterNew - waterOld;

    return InvoiceBreakdown(
      roomPrice: roomPrice,
      electricUsage: electricUsage,
      electricCost: electricUsage * electricPrice,
      waterUsage: waterUsage,
      waterCost: waterUsage * waterPrice,
      serviceFee: serviceFee,
      otherFee: otherFee,
    );
  }

  /// Han dong tien: ngay [dueDay] cua thang ke tiep ky hoa don.
  /// VD: hoa don thang 12/2026, dueDay = 5 -> han 05/01/2027.
  static DateTime dueDateFor(DateTime month, {int dueDay = 5}) {
    // DateTime tu dong xu ly thang 13 -> thang 1 nam sau.
    return DateTime(month.year, month.month + 1, dueDay, 23, 59);
  }
}
