import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import 'model_utils.dart';

class Contract {
  final String id;
  final String landlordId;
  final String roomId;
  final String roomName;
  final String tenantId;
  final String tenantName;
  final DateTime startDate;
  final DateTime endDate;
  final int depositAmount;
  final int monthlyRent;
  final int paymentDueDay;
  final String terms;
  final String status;
  final DateTime createdAt;

  const Contract({
    required this.id,
    required this.landlordId,
    required this.roomId,
    required this.roomName,
    required this.tenantId,
    required this.tenantName,
    required this.startDate,
    required this.endDate,
    this.depositAmount = 0,
    required this.monthlyRent,
    this.paymentDueDay = 5,
    this.terms = '',
    this.status = ContractStatus.active,
    required this.createdAt,
  });

  bool get isActive => status == ContractStatus.active;

  int daysRemaining([DateTime? now]) {
    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    return end.difference(today).inDays;
  }

  bool isExpiringSoon([DateTime? now]) {
    if (!isActive) return false;
    final left = daysRemaining(now);
    return left >= 0 && left <= 30;
  }

  bool isExpired([DateTime? now]) => isActive && daysRemaining(now) < 0;

  factory Contract.fromMap(String id, Map<String, dynamic> map) {
    return Contract(
      id: id,
      landlordId: map['landlordId'] as String? ?? '',
      roomId: map['roomId'] as String? ?? '',
      roomName: map['roomName'] as String? ?? '',
      tenantId: map['tenantId'] as String? ?? '',
      tenantName: map['tenantName'] as String? ?? '',
      startDate: readDate(map['startDate']),
      endDate: readDate(map['endDate']),
      depositAmount: readInt(map['depositAmount']),
      monthlyRent: readInt(map['monthlyRent']),
      paymentDueDay: readInt(map['paymentDueDay'], 5),
      terms: map['terms'] as String? ?? '',
      status: map['status'] as String? ?? ContractStatus.active,
      createdAt: readDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'landlordId': landlordId,
      'roomId': roomId,
      'roomName': roomName,
      'tenantId': tenantId,
      'tenantName': tenantName,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'depositAmount': depositAmount,
      'monthlyRent': monthlyRent,
      'paymentDueDay': paymentDueDay,
      'terms': terms,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

class RoomResident {
  final String id;
  final String landlordId;
  final String roomId;
  final String tenantId;
  final String fullName;
  final String phone;
  final String cccd;
  final String relationship;
  final DateTime createdAt;

  const RoomResident({
    required this.id,
    required this.landlordId,
    required this.roomId,
    required this.tenantId,
    required this.fullName,
    required this.phone,
    this.cccd = '',
    this.relationship = 'Thành viên',
    required this.createdAt,
  });

  factory RoomResident.fromMap(String id, Map<String, dynamic> map) {
    return RoomResident(
      id: id,
      landlordId: map['landlordId'] as String? ?? '',
      roomId: map['roomId'] as String? ?? '',
      tenantId: map['tenantId'] as String? ?? '',
      fullName: map['fullName'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      cccd: map['cccd'] as String? ?? '',
      relationship: map['relationship'] as String? ?? 'Thành viên',
      createdAt: readDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'landlordId': landlordId,
      'roomId': roomId,
      'tenantId': tenantId,
      'fullName': fullName,
      'phone': phone,
      'cccd': cccd,
      'relationship': relationship,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
