import 'package:flutter_test/flutter_test.dart';
import 'package:smart_tro/core/constants.dart';
import 'package:smart_tro/models/app_user.dart';
import 'package:smart_tro/models/contract.dart';
import 'package:smart_tro/models/invoice.dart';
import 'package:smart_tro/models/issue_report.dart';
import 'package:smart_tro/models/room.dart';
import 'package:smart_tro/services/vietqr_service.dart';

void main() {
  group('VietQrService', () {
    test('tao URL VietQR chuan khi du thong tin', () {
      final url = VietQrService.buildQrUrl(
        bankBin: '970422',
        accountNumber: '0123456789',
        amount: 3500000,
        addInfo: 'Phòng P101 2026-12',
        accountName: 'NGUYEN VAN A',
      );
      expect(url, isNotNull);
      expect(url, contains('https://img.vietqr.io/image/970422-0123456789-compact2.png'));
      expect(url, contains('amount=3500000'));
      expect(url, contains('addInfo=Phong+P101+2026-12'));
      expect(url, contains('accountName=NGUYEN+VAN+A'));
    });

    test('tra ve null neu thieu bin, stk hoac so tien <= 0', () {
      expect(
        VietQrService.buildQrUrl(
          bankBin: '',
          accountNumber: '0123456789',
          amount: 100000,
          addInfo: 'P101',
        ),
        isNull,
      );
      expect(
        VietQrService.buildQrUrl(
          bankBin: '970422',
          accountNumber: '0123456789',
          amount: 0,
          addInfo: 'P101',
        ),
        isNull,
      );
    });
  });

  group('Contract & RoomResident', () {
    test('tinh ngay con lai va trang thai sap het han / qua han', () {
      final now = DateTime(2026, 12, 11);
      final expiring = Contract(
        id: 'c1',
        landlordId: 'l1',
        roomId: 'r1',
        roomName: 'P101',
        tenantId: 't1',
        tenantName: 'An',
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 12, 25),
        monthlyRent: 3000000,
        depositAmount: 3000000,
        createdAt: now,
      );
      expect(expiring.daysRemaining(now), 14);
      expect(expiring.isExpiringSoon(now), isTrue);
      expect(expiring.isExpired(now), isFalse);

      final expired = Contract(
        id: 'c2',
        landlordId: 'l1',
        roomId: 'r1',
        roomName: 'P101',
        tenantId: 't1',
        tenantName: 'An',
        startDate: DateTime(2025, 1, 1),
        endDate: DateTime(2026, 12, 1),
        monthlyRent: 3000000,
        createdAt: now,
      );
      expect(expired.isExpired(now), isTrue);
      expect(expired.isExpiringSoon(now), isFalse);
    });

    test('serialize va deserialize Contract & RoomResident', () {
      final now = DateTime(2026, 12, 11);
      final resident = RoomResident(
        id: 'res1',
        landlordId: 'l1',
        roomId: 'r1',
        tenantId: 't1',
        fullName: 'Nguyen Van B',
        phone: '0912345678',
        cccd: '001201012345',
        relationship: 'Bạn ở cùng',
        createdAt: now,
      );
      final decoded = RoomResident.fromMap('res1', resident.toMap());
      expect(decoded.fullName, 'Nguyen Van B');
      expect(decoded.cccd, '001201012345');
      expect(decoded.relationship, 'Bạn ở cùng');
    });
  });

  group('AppUser VietQR & IssueReport images', () {
    test('AppUser displayBankInfo tuong thich nguoc', () {
      final user = AppUser(
        uid: 'u1',
        name: 'Chu tro',
        email: 'a@b.com',
        phone: '0912345678',
        role: UserRole.landlord,
        bankBin: '970422',
        bankAccount: '0123456789',
        bankOwner: 'NGUYEN VAN A',
        createdAt: DateTime(2026, 12, 11),
      );
      expect(user.hasVietQr, isTrue);
      expect(user.displayBankInfo, 'MBBank - 0123456789 - NGUYEN VAN A');
    });

    test('IssueReport ho tro imageBase64List', () {
      final issue = IssueReport(
        id: 'i1',
        landlordId: 'l1',
        tenantId: 't1',
        tenantName: 'An',
        roomId: 'r1',
        roomName: 'P101',
        title: 'Hỏng vòi nước',
        description: 'Rò rỉ',
        imageBase64List: const ['abc123'],
        createdAt: DateTime(2026, 12, 11),
        updatedAt: DateTime(2026, 12, 11),
      );
      final decoded = IssueReport.fromMap('i1', issue.toMap());
      expect(decoded.imageBase64List, ['abc123']);
    });
  });

  group('Multi-tenant Room & Invoice', () {
    test('Room maxPeople = 2 chi cho phep toi da 2 nguoi vao phong', () {
      final now = DateTime(2026, 12, 11);
      final room1 = Room(
        id: 'r1',
        landlordId: 'l1',
        name: 'P101',
        price: 2500000,
        maxPeople: 2,
        status: RoomStatus.occupied,
        tenantId: 't1',
        tenantIds: const ['t1'],
        inviteCode: 'AB12CD',
        createdAt: now,
      );
      expect(room1.occupiedSlots, 1);
      expect(room1.hasVacancy, isTrue);
      expect(room1.isFull, isFalse);

      final room2 = Room(
        id: 'r1',
        landlordId: 'l1',
        name: 'P101',
        price: 2500000,
        maxPeople: 2,
        status: RoomStatus.occupied,
        tenantId: 't1',
        tenantIds: const ['t1', 't2'],
        inviteCode: 'AB12CD',
        createdAt: now,
      );
      expect(room2.occupiedSlots, 2);
      expect(room2.hasVacancy, isFalse);
      expect(room2.isFull, isTrue);
    });

    test('Room tuong thich nguoc du lieu cu chi co tenantId', () {
      final decoded = Room.fromMap('r1', {
        'landlordId': 'l1',
        'name': 'P102',
        'price': 2000000,
        'maxPeople': 2,
        'status': RoomStatus.occupied,
        'tenantId': 't1',
        'tenantName': 'An',
        'tenantPhone': '0912345678',
        'inviteCode': 'XYZ123',
      });
      expect(decoded.occupiedSlots, 1);
      expect(decoded.effectiveTenantIds, ['t1']);
      expect(decoded.effectiveTenants.first.name, 'An');
    });

    test('Invoice luu va doc danh sach tenantIds va paymentMethod', () {
      final now = DateTime(2026, 12, 11);
      final inv = Invoice(
        id: 'r1_2026-12',
        landlordId: 'l1',
        tenantId: 't1',
        tenantIds: const ['t1', 't2'],
        tenantName: 'An',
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
        paymentMethod: 'cash',
        createdAt: now,
        dueDate: now,
        paidAt: now,
      );
      final decoded = Invoice.fromMap(inv.id, inv.toMap());
      expect(decoded.tenantIds, ['t1', 't2']);
      expect(decoded.status, InvoiceStatus.paid);
      expect(decoded.paymentMethod, 'cash');
    });
  });
}
