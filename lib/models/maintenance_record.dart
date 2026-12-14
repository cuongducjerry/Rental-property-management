import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import 'model_utils.dart';

/// Bản ghi bảo trì / sửa chữa nhà trọ do chủ trọ tạo và cập nhật.
class MaintenanceRecord {
  final String id;
  final String landlordId;
  final String? roomId;
  final String roomName; // Rỗng hoặc "Toàn khu trọ" nếu bảo trì chung
  final String title;
  final String description;
  final int cost;
  final String status; // MaintenanceStatus.*
  final bool notifyTenants;
  final DateTime scheduledDate;
  final DateTime? completedDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  const MaintenanceRecord({
    required this.id,
    required this.landlordId,
    this.roomId,
    this.roomName = '',
    required this.title,
    this.description = '',
    this.cost = 0,
    this.status = MaintenanceStatus.scheduled,
    this.notifyTenants = true,
    required this.scheduledDate,
    this.completedDate,
    required this.createdAt,
    required this.updatedAt,
  });

  String get scopeLabel =>
      roomName.trim().isEmpty ? 'Toàn khu trọ' : 'Phòng $roomName';

  factory MaintenanceRecord.fromMap(String id, Map<String, dynamic> map) {
    return MaintenanceRecord(
      id: id,
      landlordId: map['landlordId'] as String? ?? '',
      roomId: map['roomId'] as String?,
      roomName: map['roomName'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      cost: readInt(map['cost']),
      status: map['status'] as String? ?? MaintenanceStatus.scheduled,
      notifyTenants: map['notifyTenants'] as bool? ?? true,
      scheduledDate: readDate(map['scheduledDate']),
      completedDate: readDateOrNull(map['completedDate']),
      createdAt: readDate(map['createdAt']),
      updatedAt: readDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'landlordId': landlordId,
      if (roomId != null && roomId!.isNotEmpty) 'roomId': roomId,
      'roomName': roomName,
      'title': title,
      'description': description,
      'cost': cost,
      'status': status,
      'notifyTenants': notifyTenants,
      'scheduledDate': Timestamp.fromDate(scheduledDate),
      'completedDate':
          completedDate == null ? null : Timestamp.fromDate(completedDate!),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
