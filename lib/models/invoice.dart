import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import 'model_utils.dart';

class Invoice {
  final String id;
  final String landlordId;
  final String tenantId;
  final List<String> tenantIds;
  final String tenantName;
  final String roomId;
  final String roomName;
  final String month;

  final int roomPrice;
  final int electricOld;
  final int electricNew;
  final int electricPrice;
  final int waterOld;
  final int waterNew;
  final int waterPrice;
  final String waterBillingType;
  final int serviceFee;
  final String serviceFeeType;
  final int occupantCount;
  final int otherFee;
  final String otherFeeNote;
  final int total;

  final String status;
  final String paymentMethod;
  final String sepayTransactionId;
  final DateTime createdAt;
  final DateTime dueDate;
  final DateTime? paidAt;

  const Invoice({
    required this.id,
    required this.landlordId,
    required this.tenantId,
    this.tenantIds = const [],
    required this.tenantName,
    required this.roomId,
    required this.roomName,
    required this.month,
    required this.roomPrice,
    required this.electricOld,
    required this.electricNew,
    required this.electricPrice,
    required this.waterOld,
    required this.waterNew,
    required this.waterPrice,
    this.waterBillingType = WaterBillingType.meter,
    required this.serviceFee,
    this.serviceFeeType = ServiceBillingType.perRoom,
    this.occupantCount = 1,
    this.otherFee = 0,
    this.otherFeeNote = '',
    required this.total,
    this.status = InvoiceStatus.unpaid,
    this.paymentMethod = '',
    this.sepayTransactionId = '',
    required this.createdAt,
    required this.dueDate,
    this.paidAt,
  });

  static String buildId(String roomId, String month) => '${roomId}_$month';

  int get electricUsage => electricNew - electricOld;
  int get waterUsage => waterNew - waterOld;
  int get electricCost => electricUsage * electricPrice;
  int get waterCost {
    switch (waterBillingType) {
      case WaterBillingType.fixedPerRoom:
        return waterPrice;
      case WaterBillingType.fixedPerPerson:
        return waterPrice * (occupantCount > 0 ? occupantCount : 1);
      default:
        return waterUsage * waterPrice;
    }
  }
  int get effectiveServiceFee => serviceFeeType == ServiceBillingType.perPerson
      ? serviceFee * (occupantCount > 0 ? occupantCount : 1)
      : serviceFee;
  bool get isPaid => status == InvoiceStatus.paid;

  bool isOverdue([DateTime? now]) =>
      status != InvoiceStatus.paid && (now ?? DateTime.now()).isAfter(dueDate);

  factory Invoice.fromMap(String id, Map<String, dynamic> map) {
    final primaryTenantId = map['tenantId'] as String? ?? '';
    final rawIds = map['tenantIds'];
    var parsedIds = rawIds is List
        ? rawIds.whereType<String>().where((s) => s.isNotEmpty).toList()
        : <String>[];
    if (parsedIds.isEmpty && primaryTenantId.isNotEmpty) {
      parsedIds = [primaryTenantId];
    }

    return Invoice(
      id: id,
      landlordId: map['landlordId'] as String? ?? '',
      tenantId: primaryTenantId,
      tenantIds: parsedIds,
      tenantName: map['tenantName'] as String? ?? '',
      roomId: map['roomId'] as String? ?? '',
      roomName: map['roomName'] as String? ?? '',
      month: map['month'] as String? ?? '',
      roomPrice: readInt(map['roomPrice']),
      electricOld: readInt(map['electricOld']),
      electricNew: readInt(map['electricNew']),
      electricPrice: readInt(map['electricPrice']),
      waterOld: readInt(map['waterOld']),
      waterNew: readInt(map['waterNew']),
      waterPrice: readInt(map['waterPrice']),
      waterBillingType: map['waterBillingType'] as String? ?? WaterBillingType.meter,
      serviceFee: readInt(map['serviceFee']),
      serviceFeeType: map['serviceFeeType'] as String? ?? ServiceBillingType.perRoom,
      occupantCount: readInt(map['occupantCount'], 1),
      otherFee: readInt(map['otherFee']),
      otherFeeNote: map['otherFeeNote'] as String? ?? '',
      total: readInt(map['total']),
      status: map['status'] as String? ?? InvoiceStatus.unpaid,
      paymentMethod: map['paymentMethod'] as String? ?? '',
      sepayTransactionId: map['sepayTransactionId'] as String? ?? '',
      createdAt: readDate(map['createdAt']),
      dueDate: readDate(map['dueDate']),
      paidAt: readDateOrNull(map['paidAt']),
    );
  }

  Map<String, dynamic> toMap() {
    final ids = tenantIds.isNotEmpty
        ? tenantIds
        : (tenantId.isNotEmpty ? [tenantId] : const <String>[]);
    return {
      'landlordId': landlordId,
      'tenantId': tenantId,
      'tenantIds': ids,
      'tenantName': tenantName,
      'roomId': roomId,
      'roomName': roomName,
      'month': month,
      'roomPrice': roomPrice,
      'electricOld': electricOld,
      'electricNew': electricNew,
      'electricPrice': electricPrice,
      'waterOld': waterOld,
      'waterNew': waterNew,
      'waterPrice': waterPrice,
      'waterBillingType': waterBillingType,
      'serviceFee': serviceFee,
      'serviceFeeType': serviceFeeType,
      'occupantCount': occupantCount,
      'otherFee': otherFee,
      'otherFeeNote': otherFeeNote,
      'total': total,
      'status': status,
      'paymentMethod': paymentMethod,
      if (sepayTransactionId.isNotEmpty) 'sepayTransactionId': sepayTransactionId,
      'createdAt': Timestamp.fromDate(createdAt),
      'dueDate': Timestamp.fromDate(dueDate),
      'paidAt': paidAt == null ? null : Timestamp.fromDate(paidAt!),
    };
  }
}
