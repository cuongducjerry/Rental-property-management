import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import 'app_user.dart';
import 'model_utils.dart';

class RoomTenantInfo {
  final String uid;
  final String name;
  final String phone;

  const RoomTenantInfo({
    required this.uid,
    required this.name,
    required this.phone,
  });

  factory RoomTenantInfo.fromMap(Map<String, dynamic> map) {
    return RoomTenantInfo(
      uid: map['uid'] as String? ?? '',
      name: map['name'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'phone': phone,
      };
}

class Room {
  final String id;
  final String landlordId;
  final String name;
  final int floor;
  final double area;
  final int price;
  final int maxPeople;
  final String status;
  final String? tenantId;
  final String? tenantName;
  final String? tenantPhone;
  final List<String> tenantIds;
  final List<RoomTenantInfo> tenants;
  final String inviteCode;
  final int electricIndex;
  final int waterIndex;
  final int? electricPrice;
  final int? waterPrice;
  final String? waterBillingType;
  final int? serviceFee;
  final String? serviceFeeType;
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
    this.tenantIds = const [],
    this.tenants = const [],
    required this.inviteCode,
    this.electricIndex = 0,
    this.waterIndex = 0,
    this.electricPrice,
    this.waterPrice,
    this.waterBillingType,
    this.serviceFee,
    this.serviceFeeType,
    this.note = '',
    required this.createdAt,
  });

  bool get hasCustomPricing =>
      electricPrice != null ||
      waterPrice != null ||
      waterBillingType != null ||
      serviceFee != null ||
      serviceFeeType != null;

  int effectiveElectricPrice(AppUser? landlord) =>
      electricPrice ?? landlord?.electricPrice ?? Defaults.electricPrice;

  int effectiveWaterPrice(AppUser? landlord) =>
      waterPrice ?? landlord?.waterPrice ?? Defaults.waterPrice;

  String effectiveWaterBillingType(AppUser? landlord) =>
      waterBillingType ?? landlord?.waterBillingType ?? WaterBillingType.meter;

  int effectiveServiceFee(AppUser? landlord) =>
      serviceFee ?? landlord?.serviceFee ?? Defaults.serviceFee;

  String effectiveServiceFeeType(AppUser? landlord) =>
      serviceFeeType ?? landlord?.serviceFeeType ?? ServiceBillingType.perRoom;

  int get occupiedSlots => tenantIds.isNotEmpty
      ? tenantIds.length
      : (tenantId != null && tenantId!.isNotEmpty ? 1 : 0);

  bool get isOccupied => occupiedSlots > 0;
  bool get isVacant => status == RoomStatus.vacant && !isOccupied;
  bool get hasVacancy =>
      status != RoomStatus.maintenance && occupiedSlots < maxPeople;
  bool get isFull => occupiedSlots >= maxPeople;

  List<String> get effectiveTenantIds {
    if (tenantIds.isNotEmpty) return tenantIds;
    if (tenantId != null && tenantId!.isNotEmpty) return [tenantId!];
    return const [];
  }

  List<RoomTenantInfo> get effectiveTenants {
    if (tenants.isNotEmpty) return tenants;
    if (tenantId != null && tenantId!.isNotEmpty) {
      return [
        RoomTenantInfo(
          uid: tenantId!,
          name: tenantName ?? '',
          phone: tenantPhone ?? '',
        ),
      ];
    }
    return const [];
  }

  factory Room.fromMap(String id, Map<String, dynamic> map) {
    final legacyId = map['tenantId'] as String?;
    final legacyName = map['tenantName'] as String?;
    final legacyPhone = map['tenantPhone'] as String?;

    final rawIds = map['tenantIds'];
    var parsedIds = rawIds is List
        ? rawIds.whereType<String>().where((s) => s.isNotEmpty).toList()
        : <String>[];
    if (parsedIds.isEmpty && legacyId != null && legacyId.isNotEmpty) {
      parsedIds = [legacyId];
    }

    final rawTenants = map['tenants'];
    var parsedTenants = rawTenants is List
        ? rawTenants
            .whereType<Map>()
            .map((e) => RoomTenantInfo.fromMap(Map<String, dynamic>.from(e)))
            .where((t) => t.uid.isNotEmpty)
            .toList()
        : <RoomTenantInfo>[];
    if (parsedTenants.isEmpty && legacyId != null && legacyId.isNotEmpty) {
      parsedTenants = [
        RoomTenantInfo(
          uid: legacyId,
          name: legacyName ?? '',
          phone: legacyPhone ?? '',
        ),
      ];
    }

    return Room(
      id: id,
      landlordId: map['landlordId'] as String? ?? '',
      name: map['name'] as String? ?? '',
      floor: readInt(map['floor'], 1),
      area: readDouble(map['area'], 0),
      price: readInt(map['price']),
      maxPeople: readInt(map['maxPeople'], 1),
      status: map['status'] as String? ?? RoomStatus.vacant,
      tenantId: legacyId,
      tenantName: legacyName,
      tenantPhone: legacyPhone,
      tenantIds: parsedIds,
      tenants: parsedTenants,
      inviteCode: map['inviteCode'] as String? ?? '',
      electricIndex: readInt(map['electricIndex']),
      waterIndex: readInt(map['waterIndex']),
      electricPrice: readIntOrNull(map['electricPrice']),
      waterPrice: readIntOrNull(map['waterPrice']),
      waterBillingType: map['waterBillingType'] as String?,
      serviceFee: readIntOrNull(map['serviceFee']),
      serviceFeeType: map['serviceFeeType'] as String?,
      note: map['note'] as String? ?? '',
      createdAt: readDate(map['createdAt']),
    );
  }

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
      'tenantIds': tenantIds,
      'tenants': tenants.map((t) => t.toMap()).toList(),
      'inviteCode': inviteCode,
      'electricIndex': electricIndex,
      'waterIndex': waterIndex,
      'electricPrice': electricPrice,
      'waterPrice': waterPrice,
      'waterBillingType': waterBillingType,
      'serviceFee': serviceFee,
      'serviceFeeType': serviceFeeType,
      'note': note,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
