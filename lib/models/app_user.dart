import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import 'model_utils.dart';

/// Nguoi dung cua he thong (collection `users`, id = uid cua Firebase Auth).
///
/// - Chu tro: co them thong tin nha tro, bang gia dien nuoc, tai khoan ngan hang
///   va toa do tren ban do.
/// - Nguoi thue: co `landlordId` va `roomId` sau khi vao phong bang ma moi.
class AppUser {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String role;

  // ----- Thong tin rieng cua nguoi thue -----
  final String? landlordId;
  final String? roomId;

  // ----- Thong tin rieng cua chu tro -----
  final String houseName;
  final String address;
  final double? latitude;
  final double? longitude;
  final int electricPrice; // VND/kWh
  final int waterPrice; // VND/m3
  final int serviceFee; // VND/thang
  final String bankInfo; // VD: "Vietcombank - 0123456789 - NGUYEN VAN A"

  final DateTime createdAt;

  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.landlordId,
    this.roomId,
    this.houseName = '',
    this.address = '',
    this.latitude,
    this.longitude,
    this.electricPrice = Defaults.electricPrice,
    this.waterPrice = Defaults.waterPrice,
    this.serviceFee = Defaults.serviceFee,
    this.bankInfo = '',
    required this.createdAt,
  });

  bool get isLandlord => role == UserRole.landlord;
  bool get isTenant => role == UserRole.tenant;

  /// Nguoi thue da duoc gan vao phong chua.
  bool get hasRoom => roomId != null && roomId!.isNotEmpty;

  /// Chu tro da chon vi tri nha tro tren ban do chua.
  bool get hasLocation => latitude != null && longitude != null;

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    return AppUser(
      uid: uid,
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      role: map['role'] as String? ?? UserRole.tenant,
      landlordId: map['landlordId'] as String?,
      roomId: map['roomId'] as String?,
      houseName: map['houseName'] as String? ?? '',
      address: map['address'] as String? ?? '',
      latitude: readDoubleOrNull(map['latitude']),
      longitude: readDoubleOrNull(map['longitude']),
      electricPrice: readInt(map['electricPrice'], Defaults.electricPrice),
      waterPrice: readInt(map['waterPrice'], Defaults.waterPrice),
      serviceFee: readInt(map['serviceFee'], Defaults.serviceFee),
      bankInfo: map['bankInfo'] as String? ?? '',
      createdAt: readDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'landlordId': landlordId,
      'roomId': roomId,
      'houseName': houseName,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'electricPrice': electricPrice,
      'waterPrice': waterPrice,
      'serviceFee': serviceFee,
      'bankInfo': bankInfo,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
