import 'package:flutter_test/flutter_test.dart';
import 'package:smart_tro/services/invoice_calculator.dart';

/// Unit Test cho logic tinh tien hoa don (theo mau AAA: Arrange - Act - Assert).
void main() {
  group('InvoiceCalculator.calculate', () {
    test('tinh dung tong tien voi du lieu binh thuong', () {
      // Arrange + Act
      final b = InvoiceCalculator.calculate(
        roomPrice: 3000000,
        electricOld: 1200,
        electricNew: 1350, // dung 150 kWh
        electricPrice: 3500,
        waterOld: 300,
        waterNew: 308, // dung 8 m3
        waterPrice: 20000,
        serviceFee: 100000,
        otherFee: 50000,
      );

      // Assert
      expect(b.electricUsage, 150);
      expect(b.electricCost, 525000);
      expect(b.waterUsage, 8);
      expect(b.waterCost, 160000);
      expect(b.total, 3000000 + 525000 + 160000 + 100000 + 50000); // 3.835.000
    });

    test('khong dung dien nuoc thi chi tinh tien phong va phi dich vu', () {
      final b = InvoiceCalculator.calculate(
        roomPrice: 2500000,
        electricOld: 500,
        electricNew: 500,
        electricPrice: 3500,
        waterOld: 40,
        waterNew: 40,
        waterPrice: 20000,
        serviceFee: 80000,
      );

      expect(b.electricCost, 0);
      expect(b.waterCost, 0);
      expect(b.otherFee, 0);
      expect(b.total, 2580000);
    });

    test('nem ArgumentError khi chi so dien moi nho hon chi so cu', () {
      expect(
        () => InvoiceCalculator.calculate(
          roomPrice: 3000000,
          electricOld: 1350,
          electricNew: 1200,
          electricPrice: 3500,
          waterOld: 0,
          waterNew: 0,
          waterPrice: 20000,
        ),
        throwsArgumentError,
      );
    });

    test('nem ArgumentError khi chi so nuoc moi nho hon chi so cu', () {
      expect(
        () => InvoiceCalculator.calculate(
          roomPrice: 3000000,
          electricOld: 0,
          electricNew: 10,
          electricPrice: 3500,
          waterOld: 50,
          waterNew: 49,
          waterPrice: 20000,
        ),
        throwsArgumentError,
      );
    });

    test('nem ArgumentError khi co gia tri am', () {
      expect(
        () => InvoiceCalculator.calculate(
          roomPrice: -1,
          electricOld: 0,
          electricNew: 0,
          electricPrice: 3500,
          waterOld: 0,
          waterNew: 0,
          waterPrice: 20000,
        ),
        throwsArgumentError,
      );
    });
  });

  group('InvoiceCalculator.dueDateFor', () {
    test('han dong la ngay 5 cua thang ke tiep', () {
      final due = InvoiceCalculator.dueDateFor(DateTime(2026, 11));
      expect(due.year, 2026);
      expect(due.month, 12);
      expect(due.day, 5);
    });

    test('hoa don thang 12 co han sang thang 1 nam sau', () {
      final due = InvoiceCalculator.dueDateFor(DateTime(2026, 12));
      expect(due.year, 2027);
      expect(due.month, 1);
      expect(due.day, 5);
    });
  });
}
