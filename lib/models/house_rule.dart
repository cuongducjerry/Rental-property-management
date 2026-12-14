import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_utils.dart';

/// Một điều khoản trong Sổ quy định nhà trọ.
class HouseRule {
  final String id;
  final String landlordId;
  final String title;
  final String content;
  final int order;
  final bool isActive;
  final DateTime updatedAt;

  const HouseRule({
    required this.id,
    required this.landlordId,
    required this.title,
    required this.content,
    this.order = 1,
    this.isActive = true,
    required this.updatedAt,
  });

  factory HouseRule.fromMap(String id, Map<String, dynamic> map) {
    return HouseRule(
      id: id,
      landlordId: map['landlordId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      content: map['content'] as String? ?? '',
      order: readInt(map['order'], 1),
      isActive: map['isActive'] as bool? ?? true,
      updatedAt: readDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'landlordId': landlordId,
      'title': title,
      'content': content,
      'order': order,
      'isActive': isActive,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
