import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import 'model_utils.dart';

class IssueReport {
  final String id;
  final String landlordId;
  final String tenantId;
  final String tenantName;
  final String roomId;
  final String roomName;
  final String title;
  final String description;
  final String priority;
  final String status;
  final String landlordNote;
  final List<String> imageBase64List;
  final DateTime createdAt;
  final DateTime updatedAt;

  const IssueReport({
    required this.id,
    required this.landlordId,
    required this.tenantId,
    required this.tenantName,
    required this.roomId,
    required this.roomName,
    required this.title,
    required this.description,
    this.priority = IssuePriority.medium,
    this.status = IssueStatus.pending,
    this.landlordNote = '',
    this.imageBase64List = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  factory IssueReport.fromMap(String id, Map<String, dynamic> map) {
    final rawImages = map['imageBase64List'];
    final images = rawImages is List
        ? rawImages.whereType<String>().where((s) => s.isNotEmpty).toList()
        : const <String>[];
    return IssueReport(
      id: id,
      landlordId: map['landlordId'] as String? ?? '',
      tenantId: map['tenantId'] as String? ?? '',
      tenantName: map['tenantName'] as String? ?? '',
      roomId: map['roomId'] as String? ?? '',
      roomName: map['roomName'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      priority: map['priority'] as String? ?? IssuePriority.medium,
      status: map['status'] as String? ?? IssueStatus.pending,
      landlordNote: map['landlordNote'] as String? ?? '',
      imageBase64List: images,
      createdAt: readDate(map['createdAt']),
      updatedAt: readDate(map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'landlordId': landlordId,
      'tenantId': tenantId,
      'tenantName': tenantName,
      'roomId': roomId,
      'roomName': roomName,
      'title': title,
      'description': description,
      'priority': priority,
      'status': status,
      'landlordNote': landlordNote,
      'imageBase64List': imageBase64List,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}
