/// Logic nghiep vu tinh tien hoa don (thuan Dart, khong phu thuoc Flutter/Firebase
/// nen de dang viet Unit Test).
library;

import '../core/constants.dart';

/// Ket qua tinh tien chi tiet cua mot hoa don.
class InvoiceBreakdown {
  final int roomPrice;
  final int electricUsage; // kWh
  final int electricCost;
  final int waterUsage; // m3 (0 neu tinh co dinh)
  final int waterCost;
  final String waterBillingType;
  final int serviceFee;
  final String serviceFeeType;
  final int occupantCount;
  final int otherFee;

  const InvoiceBreakdown({
    required this.roomPrice,
    required this.electricUsage,
    required this.electricCost,
    required this.waterUsage,
    required this.waterCost,
    this.waterBillingType = WaterBillingType.meter,
    required this.serviceFee,
    this.serviceFeeType = ServiceBillingType.perRoom,
    this.occupantCount = 1,
    required this.otherFee,
  });

  /// Tong tien phai tra.
  int get total => roomPrice + electricCost + waterCost + serviceFee + otherFee;
}

class InvoiceCalculator {
  InvoiceCalculator._();

  /// Tinh tien phong theo cong thuc linh hoat:
  ///
  /// Tong = Gia phong
  ///      + (Chi so dien moi - cu) x Don gia dien
  ///      + Tien nuoc (theo khoi m3 / co dinh theo phong / co dinh theo nguoi)
  ///      + Phi dich vu (theo phong / theo nguoi)
  ///      + Phi khac
  ///
  /// Nem [ArgumentError] neu du lieu khong hop le.
  static InvoiceBreakdown calculate({
    required int roomPrice,
    required int electricOld,
    required int electricNew,
    required int electricPrice,
    required int waterOld,
    required int waterNew,
    required int waterPrice,
    String waterBillingType = WaterBillingType.meter,
    int serviceFee = 0,
    String serviceFeeType = ServiceBillingType.perRoom,
    int occupantCount = 1,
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
    if (occupantCount <= 0) {
      throw ArgumentError.value(occupantCount, 'occupantCount', 'Phải lớn hơn 0');
    }
    if (electricNew < electricOld) {
      throw ArgumentError('Chỉ số điện mới ($electricNew) nhỏ hơn chỉ số cũ ($electricOld)');
    }
    if (waterBillingType == WaterBillingType.meter && waterNew < waterOld) {
      throw ArgumentError('Chỉ số nước mới ($waterNew) nhỏ hơn chỉ số cũ ($waterOld)');
    }

    final electricUsage = electricNew - electricOld;
    final waterUsage =
        waterBillingType == WaterBillingType.meter ? (waterNew - waterOld) : 0;

    final int waterCost;
    switch (waterBillingType) {
      case WaterBillingType.fixedPerRoom:
        waterCost = waterPrice;
      case WaterBillingType.fixedPerPerson:
        waterCost = waterPrice * occupantCount;
      default:
        waterCost = waterUsage * waterPrice;
    }

    final effectiveServiceFee = serviceFeeType == ServiceBillingType.perPerson
        ? serviceFee * occupantCount
        : serviceFee;

    return InvoiceBreakdown(
      roomPrice: roomPrice,
      electricUsage: electricUsage,
      electricCost: electricUsage * electricPrice,
      waterUsage: waterUsage,
      waterCost: waterCost,
      waterBillingType: waterBillingType,
      serviceFee: effectiveServiceFee,
      serviceFeeType: serviceFeeType,
      occupantCount: occupantCount,
      otherFee: otherFee,
    );
  }

  /// Han dong tien: ngay [dueDay] cua thang ke tiep ky hoa don.
  static DateTime dueDateFor(DateTime month, {int dueDay = 5}) {
    return DateTime(month.year, month.month + 1, dueDay, 23, 59);
  }
}
