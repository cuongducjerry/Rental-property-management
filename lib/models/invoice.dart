import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import 'model_utils.dart';

/// Hoa don tien phong hang thang (collection `invoices`).
///
/// Id tai lieu = "{roomId}_{month}" de moi phong chi co 1 hoa don / thang.
class Invoice {
  final String id;
  final String landlordId;
  final String tenantId;
  final String tenantName;
  final String roomId;
  final String roomName;
  final String month; // "yyyy-MM"

  final int roomPrice;
  final int electricOld;
  final int electricNew;
  final int electricPrice;
  final int waterOld;
  final int waterNew;
  final int waterPrice;
  final int serviceFee;
  final int otherFee;
  final String otherFeeNote;
  final int total;

  final String status; // InvoiceStatus
  final DateTime createdAt;
  final DateTime dueDate;
  final DateTime? paidAt;

  const Invoice({
    required this.id,
    required this.landlordId,
    required this.tenantId,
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
    required this.serviceFee,
    this.otherFee = 0,
    this.otherFeeNote = '',
    required this.total,
    this.status = InvoiceStatus.unpaid,
    required this.createdAt,
    required this.dueDate,
    this.paidAt,
  });

  /// Tao id theo quy uoc "{roomId}_{month}".
  static String buildId(String roomId, String month) => '${roomId}_$month';

  int get electricUsage => electricNew - electricOld;
  int get waterUsage => waterNew - waterOld;
  int get electricCost => electricUsage * electricPrice;
  int get waterCost => waterUsage * waterPrice;

  bool get isPaid => status == InvoiceStatus.paid;

  /// Qua han: chua thanh toan va da qua han dong tien.
  bool isOverdue([DateTime? now]) =>
      status != InvoiceStatus.paid && (now ?? DateTime.now()).isAfter(dueDate);

  factory Invoice.fromMap(String id, Map<String, dynamic> map) {
    return Invoice(
      id: id,
      landlordId: map['landlordId'] as String? ?? '',
      tenantId: map['tenantId'] as String? ?? '',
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
      serviceFee: readInt(map['serviceFee']),
      otherFee: readInt(map['otherFee']),
      otherFeeNote: map['otherFeeNote'] as String? ?? '',
      total: readInt(map['total']),
      status: map['status'] as String? ?? InvoiceStatus.unpaid,
      createdAt: readDate(map['createdAt']),
      dueDate: readDate(map['dueDate']),
      paidAt: readDateOrNull(map['paidAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'landlordId': landlordId,
      'tenantId': tenantId,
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
      'serviceFee': serviceFee,
      'otherFee': otherFee,
      'otherFeeNote': otherFeeNote,
      'total': total,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'dueDate': Timestamp.fromDate(dueDate),
      'paidAt': paidAt == null ? null : Timestamp.fromDate(paidAt!),
    };
  }
}
