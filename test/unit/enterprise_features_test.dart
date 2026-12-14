import 'package:flutter_test/flutter_test.dart';
import 'package:smart_tro/core/constants.dart';
import 'package:smart_tro/core/validators.dart';
import 'package:smart_tro/models/app_user.dart';
import 'package:smart_tro/models/cashflow_entry.dart';
import 'package:smart_tro/models/invoice.dart';
import 'package:smart_tro/models/room.dart';
import 'package:smart_tro/services/cashflow_calculator.dart';
import 'package:smart_tro/services/invoice_calculator.dart';
import 'package:smart_tro/services/room_generator.dart';

void main() {
  group('RoomGenerator', () {
    test('distributes 4 rooms across 2 floors evenly', () {
      final rooms = RoomGenerator.generate(
        totalRooms: 4,
        totalFloors: 2,
        prefix: 'P',
        namingStyle: RoomNamingStyle.floorBased,
      );
      expect(rooms.length, 4);
      expect(rooms.map((r) => '${r.floor}:${r.name}').toList(), [
        '1:P101',
        '1:P102',
        '2:P201',
        '2:P202',
      ]);
    });

    test('distributes uneven 5 rooms across 2 floors (3 on floor 1, 2 on floor 2)', () {
      final dist = RoomGenerator.distributeRoomsPerFloor(
        totalRooms: 5,
        totalFloors: 2,
      );
      expect(dist, [3, 2]);
    });

    test('supports sequential naming style across floors', () {
      final rooms = RoomGenerator.generate(
        totalRooms: 4,
        totalFloors: 2,
        prefix: 'A',
        namingStyle: RoomNamingStyle.sequential,
      );
      expect(rooms.map((r) => '${r.floor}:${r.name}').toList(), [
        '1:A01',
        '1:A02',
        '2:A03',
        '2:A04',
      ]);
    });

    test('throws when floors exceed rooms', () {
      expect(
        () => RoomGenerator.generate(totalRooms: 2, totalFloors: 3),
        throwsArgumentError,
      );
    });
  });

  group('InvoiceCalculator flexible water and service billing', () {
    test('fixed water per room ignores meter readings', () {
      final b = InvoiceCalculator.calculate(
        roomPrice: 2500000,
        electricOld: 100,
        electricNew: 150,
        electricPrice: 3500,
        waterOld: 10,
        waterNew: 10,
        waterPrice: 120000,
        waterBillingType: WaterBillingType.fixedPerRoom,
        serviceFee: 50000,
        serviceFeeType: ServiceBillingType.perPerson,
        occupantCount: 3,
      );
      expect(b.waterUsage, 0);
      expect(b.waterCost, 120000);
      expect(b.serviceFee, 150000);
      expect(b.total, 2500000 + 50 * 3500 + 120000 + 150000);
    });

    test('fixed water per person multiplies by occupantCount', () {
      final b = InvoiceCalculator.calculate(
        roomPrice: 2000000,
        electricOld: 0,
        electricNew: 10,
        electricPrice: 3500,
        waterOld: 0,
        waterNew: 0,
        waterPrice: 80000,
        waterBillingType: WaterBillingType.fixedPerPerson,
        occupantCount: 2,
      );
      expect(b.waterCost, 160000);
    });
  });

  group('CashflowCalculator', () {
    test('computes monthly income, expense and net profit accurately', () {
      final now = DateTime(2026, 12, 10);
      final invoices = [
        Invoice(
          id: 'r1_2026-12',
          landlordId: 'l1',
          tenantId: 't1',
          tenantName: 'A',
          roomId: 'r1',
          roomName: 'P101',
          month: '2026-12',
          roomPrice: 2500000,
          electricOld: 0,
          electricNew: 10,
          electricPrice: 3500,
          waterOld: 0,
          waterNew: 2,
          waterPrice: 20000,
          serviceFee: 100000,
          total: 2675000,
          status: InvoiceStatus.paid,
          createdAt: now,
          dueDate: now,
        ),
        Invoice(
          id: 'r2_2026-12',
          landlordId: 'l1',
          tenantId: 't2',
          tenantName: 'B',
          roomId: 'r2',
          roomName: 'P102',
          month: '2026-12',
          roomPrice: 2500000,
          electricOld: 0,
          electricNew: 0,
          electricPrice: 3500,
          waterOld: 0,
          waterNew: 0,
          waterPrice: 20000,
          serviceFee: 100000,
          total: 2600000,
          status: InvoiceStatus.unpaid, // chưa thu không tính vào thực thu
          createdAt: now,
          dueDate: now,
        ),
      ];
      final entries = [
        CashflowEntry(
          id: 'e1',
          landlordId: 'l1',
          type: CashflowType.income,
          title: 'Tiền gửi xe ngoài',
          amount: 200000,
          month: '2026-12',
          occurredAt: now,
          createdAt: now,
        ),
        CashflowEntry(
          id: 'e2',
          landlordId: 'l1',
          type: CashflowType.expense,
          category: CashflowCategory.maintenance,
          title: 'Sửa máy bơm',
          amount: 450000,
          month: '2026-12',
          occurredAt: now,
          createdAt: now,
        ),
      ];

      final summary = CashflowCalculator.summarize(
        month: '2026-12',
        invoices: invoices,
        entries: entries,
      );
      expect(summary.invoiceIncome, 2675000);
      expect(summary.otherIncome, 200000);
      expect(summary.totalIncome, 2875000);
      expect(summary.totalExpense, 450000);
      expect(summary.netProfit, 2425000);
    });
  });

  group('Validators address & houseName & roomPrefix', () {
    test('rejects nonsense or too short addresses', () {
      expect(Validators.address('abc'), isNotNull);
      expect(Validators.address('1234567890123'), isNotNull);
      expect(Validators.address('aaaaaaaaaaaa bbb ccc'), isNotNull);
      expect(Validators.address('Số 12 Nguyễn Trãi, Thanh Xuân, Hà Nội'), isNull);
    });

    test('validates houseName and roomPrefix', () {
      expect(Validators.houseName('12345'), isNotNull);
      expect(Validators.houseName('Nhà trọ Hòa Bình'), isNull);
      expect(Validators.roomPrefix('P'), isNull);
      expect(Validators.roomPrefix('P@#'), isNotNull);
    });
  });

  group('Room effective pricing & single-floor generator', () {
    test('inherits landlord defaults when room overrides are null, and uses overrides when set', () {
      final now = DateTime(2026, 12, 10);
      final landlord = AppUser(
        uid: 'l1',
        name: 'Chủ trọ',
        email: 'a@b.com',
        phone: '0901234567',
        role: UserRole.landlord,
        electricPrice: 3800,
        waterPrice: 22000,
        waterBillingType: WaterBillingType.meter,
        serviceFee: 120000,
        serviceFeeType: ServiceBillingType.perRoom,
        createdAt: now,
      );

      final inheritedRoom = Room(
        id: 'r1',
        landlordId: 'l1',
        name: 'P101',
        price: 2500000,
        inviteCode: 'ABC123',
        createdAt: now,
      );
      expect(inheritedRoom.hasCustomPricing, isFalse);
      expect(inheritedRoom.effectiveElectricPrice(landlord), 3800);
      expect(inheritedRoom.effectiveWaterPrice(landlord), 22000);
      expect(inheritedRoom.effectiveWaterBillingType(landlord), WaterBillingType.meter);
      expect(inheritedRoom.effectiveServiceFee(landlord), 120000);
      expect(inheritedRoom.effectiveServiceFeeType(landlord), ServiceBillingType.perRoom);

      final customRoom = Room(
        id: 'r2',
        landlordId: 'l1',
        name: 'P102',
        price: 3500000,
        inviteCode: 'XYZ789',
        electricPrice: 4000,
        waterPrice: 100000,
        waterBillingType: WaterBillingType.fixedPerPerson,
        serviceFee: 70000,
        serviceFeeType: ServiceBillingType.perPerson,
        createdAt: now,
      );
      expect(customRoom.hasCustomPricing, isTrue);
      expect(customRoom.effectiveElectricPrice(landlord), 4000);
      expect(customRoom.effectiveWaterPrice(landlord), 100000);
      expect(customRoom.effectiveWaterBillingType(landlord), WaterBillingType.fixedPerPerson);
      expect(customRoom.effectiveServiceFee(landlord), 70000);
      expect(customRoom.effectiveServiceFeeType(landlord), ServiceBillingType.perPerson);
    });

    test('RoomGenerator.generateForFloor respects floor and startIndex', () {
      final rooms = RoomGenerator.generateForFloor(
        floor: 3,
        count: 3,
        prefix: 'P',
        startIndex: 4,
      );
      expect(rooms.map((r) => '${r.floor}:${r.name}').toList(), [
        '3:P304',
        '3:P305',
        '3:P306',
      ]);
    });

    test('Invoice money components always sum exactly to Invoice.total across all billing modes', () {
      final now = DateTime(2026, 12, 14);
      for (final wMode in WaterBillingType.all) {
        for (final sMode in ServiceBillingType.all) {
          const occupants = 3;
          final breakdown = InvoiceCalculator.calculate(
            roomPrice: 2500000,
            electricOld: 100,
            electricNew: 140,
            electricPrice: 3500,
            waterOld: 10,
            waterNew: 15,
            waterPrice: wMode == WaterBillingType.meter ? 20000 : 50000,
            waterBillingType: wMode,
            serviceFee: 60000,
            serviceFeeType: sMode,
            occupantCount: occupants,
            otherFee: 25000,
          );

          final inv = Invoice.fromMap(
            'r1_2026-12',
            Invoice(
              id: 'r1_2026-12',
              landlordId: 'l1',
              tenantId: 't1',
              tenantName: 'A',
              roomId: 'r1',
              roomName: 'P101',
              month: '2026-12',
              roomPrice: 2500000,
              electricOld: 100,
              electricNew: 140,
              electricPrice: 3500,
              waterOld: 10,
              waterNew: 15,
              waterPrice: wMode == WaterBillingType.meter ? 20000 : 50000,
              waterBillingType: wMode,
              serviceFee: 60000,
              serviceFeeType: sMode,
              occupantCount: occupants,
              otherFee: 25000,
              total: breakdown.total,
              createdAt: now,
              dueDate: now,
            ).toMap(),
          );

          final recomputedSum = inv.roomPrice +
              inv.electricCost +
              inv.waterCost +
              inv.effectiveServiceFee +
              inv.otherFee;
          expect(recomputedSum, inv.total);
        }
      }
    });
  });
}
