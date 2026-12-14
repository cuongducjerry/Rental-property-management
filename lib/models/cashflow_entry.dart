import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import 'model_utils.dart';

/// Giao dịch thu/chi ngoài hóa đơn tiền phòng (VD: sửa chữa, điện nước tổng, thu khác).
class CashflowEntry {
  final String id;
  final String landlordId;
  final String type; // CashflowType.income | CashflowType.expense
  final String category; // CashflowCategory.*
  final String title;
  final int amount;
  final String month; // yyyy-MM
  final String note;
  final String? maintenanceId;
  final DateTime occurredAt;
  final DateTime createdAt;

  const CashflowEntry({
    required this.id,
    required this.landlordId,
    required this.type,
    this.category = CashflowCategory.other,
    required this.title,
    required this.amount,
    required this.month,
    this.note = '',
    this.maintenanceId,
    required this.occurredAt,
    required this.createdAt,
  });

  bool get isIncome => type == CashflowType.income;
  bool get isExpense => type == CashflowType.expense;

  factory CashflowEntry.fromMap(String id, Map<String, dynamic> map) {
    return CashflowEntry(
      id: id,
      landlordId: map['landlordId'] as String? ?? '',
      type: map['type'] as String? ?? CashflowType.expense,
      category: map['category'] as String? ?? CashflowCategory.other,
      title: map['title'] as String? ?? '',
      amount: readInt(map['amount']),
      month: map['month'] as String? ?? '',
      note: map['note'] as String? ?? '',
      maintenanceId: map['maintenanceId'] as String?,
      occurredAt: readDate(map['occurredAt']),
      createdAt: readDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'landlordId': landlordId,
      'type': type,
      'category': category,
      'title': title,
      'amount': amount,
      'month': month,
      'note': note,
      if (maintenanceId != null && maintenanceId!.isNotEmpty)
        'maintenanceId': maintenanceId,
      'occurredAt': Timestamp.fromDate(occurredAt),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
