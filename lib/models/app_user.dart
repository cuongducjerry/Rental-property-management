import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import 'model_utils.dart';

class AppUser {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String role;
  final String? landlordId;
  final String? roomId;
  final String houseName;
  final String address;
  final double? latitude;
  final double? longitude;
  final int electricPrice;
  final int waterPrice;
  final int serviceFee;
  final String bankInfo;
  final String bankBin;
  final String bankAccount;
  final String bankOwner;
  final String sepayToken;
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
    this.bankBin = '',
    this.bankAccount = '',
    this.bankOwner = '',
    this.sepayToken = '',
    required this.createdAt,
  });

  bool get isLandlord => role == UserRole.landlord;
  bool get isTenant => role == UserRole.tenant;
  bool get isAdmin => role == UserRole.admin;
  bool get hasRoom => roomId != null && roomId!.isNotEmpty;
  bool get hasLocation => latitude != null && longitude != null;
  bool get hasVietQr => bankBin.isNotEmpty && bankAccount.isNotEmpty;

  String get displayBankInfo {
    if (hasVietQr) {
      final bank = VietQrBanks.byBin(bankBin)?.shortName ?? bankBin;
      final ownerPart = bankOwner.isNotEmpty ? ' - $bankOwner' : '';
      return '$bank - $bankAccount$ownerPart';
    }
    return bankInfo;
  }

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
      bankBin: map['bankBin'] as String? ?? '',
      bankAccount: map['bankAccount'] as String? ?? '',
      bankOwner: map['bankOwner'] as String? ?? '',
      sepayToken: map['sepayToken'] as String? ?? '',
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
      'bankInfo': displayBankInfo,
      'bankBin': bankBin,
      'bankAccount': bankAccount,
      'bankOwner': bankOwner,
      'sepayToken': sepayToken,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
