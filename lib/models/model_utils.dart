import 'package:cloud_firestore/cloud_firestore.dart';

// Ham tien ich dung chung khi chuyen doi du lieu Firestore <-> Model.

/// Doc gia tri thoi gian tu Firestore (Timestamp), DateTime hoac null.
DateTime readDate(dynamic value) {
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  return DateTime.now();
}

/// Doc thoi gian co the null.
DateTime? readDateOrNull(dynamic value) => value == null ? null : readDate(value);

/// Doc so nguyen an toan (Firestore co the tra ve int hoac double).
int readInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

/// Doc so thuc an toan.
double readDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

/// Doc so thuc co the null (toa do ban do).
double? readDoubleOrNull(dynamic value) => value is num ? value.toDouble() : null;

/// Doc so nguyen co the null.
int? readIntOrNull(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.round();
  if (value is String) return int.tryParse(value);
  return null;
}
