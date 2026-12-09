import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import 'model_utils.dart';

/// Phong tro (collection `rooms`).
class Room {
  final String id;
  final String landlordId;
  final String name; // VD: "P101"
  final int floor;
  final double area; // m2
  final int price; // Gia thue / thang (VND)
  final int maxPeople;
  final String status; // RoomStatus
  final String? tenantId;
  final String? tenantName;
  final String? tenantPhone;
  final String inviteCode; // Ma 6 ky tu de nguoi thue vao phong
  final int electricIndex; // Chi so cong to dien hien tai
  final int waterIndex; // Chi so dong ho nuoc hien tai
  final String note;
  final DateTime createdAt;

  const Room({
    required this.id,
    required this.landlordId,
    required this.name,
    this.floor = 1,
    this.area = 20,
    required this.price,
    this.maxPeople = 2,
    this.status = RoomStatus.vacant,
    this.tenantId,
    this.tenantName,
    this.tenantPhone,
    required this.inviteCode,
    this.electricIndex = 0,
    this.waterIndex = 0,
    this.note = '',
    required this.createdAt,
  });

  bool get isOccupied => tenantId != null && tenantId!.isNotEmpty;
  bool get isVacant => status == RoomStatus.vacant;

  factory Room.fromMap(String id, Map<String, dynamic> map) {
    return Room(
      id: id,
      landlordId: map['landlordId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      floor: readInt(map['floor'], 1),
      area: readDouble(map['area'], 0),
      price: readInt(map['price']),
      maxPeople: readInt(map['maxPeople'], 1),
      status: map['status'] as String? ?? RoomStatus.vacant,
      tenantId: map['tenantId'] as String?,
      tenantName: map['tenantName'] as String?,
      tenantPhone: map['tenantPhone'] as String?,
      inviteCode: map['inviteCode'] as String? ?? '',
      electricIndex: readInt(map['electricIndex']),
      waterIndex: readInt(map['waterIndex']),
      note: map['note'] as String? ?? '',
      createdAt: readDate(map['createdAt']),
    );
  }

  /// Luu y: cac truong tenant* luon duoc ghi (ke ca null) de Security Rules
  /// co the kiem tra `resource.data.tenantId == null` khi nguoi thue vao phong.
  Map<String, dynamic> toMap() {
    return {
      'landlordId': landlordId,
      'name': name,
      'floor': floor,
      'area': area,
      'price': price,
      'maxPeople': maxPeople,
      'status': status,
      'tenantId': tenantId,
      'tenantName': tenantName,
      'tenantPhone': tenantPhone,
      'inviteCode': inviteCode,
      'electricIndex': electricIndex,
      'waterIndex': waterIndex,
      'note': note,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
