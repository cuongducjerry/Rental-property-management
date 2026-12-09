import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_tro/core/constants.dart';
import 'package:smart_tro/models/app_user.dart';
import 'package:smart_tro/models/invoice.dart';
import 'package:smart_tro/models/room.dart';

/// Kiem tra chuyen doi Model <-> Map (du lieu luu tren Firestore).
void main() {
  test('Room.toMap -> Room.fromMap giu nguyen du lieu', () {
    final room = Room(
      id: 'r1',
      landlordId: 'l1',
      name: 'P101',
      floor: 1,
      area: 22.5,
      price: 3000000,
      maxPeople: 3,
      inviteCode: 'ABC234',
      electricIndex: 1200,
      waterIndex: 300,
      createdAt: DateTime(2026, 12, 1),
    );

    final map = room.toMap();
    final copy = Room.fromMap('r1', map);

    expect(map.containsKey('tenantId'), isTrue, reason: 'tenantId phai duoc ghi ke ca khi null');
    expect(map['createdAt'], isA<Timestamp>());
    expect(copy.name, 'P101');
    expect(copy.area, 22.5);
    expect(copy.price, 3000000);
    expect(copy.status, RoomStatus.vacant);
    expect(copy.isOccupied, isFalse);
    expect(copy.createdAt, DateTime(2026, 12, 1));
  });

  test('Invoice tinh dung luong tieu thu va trang thai qua han', () {
    final invoice = Invoice(
      id: Invoice.buildId('r1', '2026-11'),
      landlordId: 'l1',
      tenantId: 't1',
      tenantName: 'Nguyen Van A',
      roomId: 'r1',
      roomName: 'P101',
      month: '2026-11',
      roomPrice: 3000000,
      electricOld: 100,
      electricNew: 180,
      electricPrice: 3500,
      waterOld: 10,
      waterNew: 15,
      waterPrice: 20000,
      serviceFee: 100000,
      total: 3000000 + 280000 + 100000 + 100000,
      createdAt: DateTime(2026, 11, 30),
      dueDate: DateTime(2026, 12, 5),
    );

    expect(invoice.id, 'r1_2026-11');
    expect(invoice.electricUsage, 80);
    expect(invoice.waterCost, 100000);
    expect(invoice.isOverdue(DateTime(2026, 12, 4)), isFalse);
    expect(invoice.isOverdue(DateTime(2026, 12, 6)), isTrue);

    final copy = Invoice.fromMap(invoice.id, invoice.toMap());
    expect(copy.total, invoice.total);
    expect(copy.status, InvoiceStatus.unpaid);
    expect(copy.paidAt, isNull);
  });

  test('AppUser dung gia mac dinh khi thieu bang gia', () {
    final user = AppUser.fromMap('u1', {
      'name': 'Chu Tro',
      'email': 'a@b.com',
      'phone': '0912345678',
      'role': UserRole.landlord,
    });
    expect(user.isLandlord, isTrue);
    expect(user.electricPrice, Defaults.electricPrice);
    expect(user.hasLocation, isFalse);
    expect(user.hasRoom, isFalse);
  });
}
