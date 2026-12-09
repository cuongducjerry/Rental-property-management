import 'package:cloud_firestore/cloud_firestore.dart';

import 'model_utils.dart';

/// Thong bao trong ung dung (collection `notifications`).
class AppNotification {
  final String id;
  final String userId; // Nguoi nhan
  final String title;
  final String body;
  final String type; // NotificationType
  final bool read;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    this.read = false,
    required this.createdAt,
  });

  factory AppNotification.fromMap(String id, Map<String, dynamic> map) {
    return AppNotification(
      id: id,
      userId: map['userId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      type: map['type'] as String? ?? '',
      read: map['read'] as bool? ?? false,
      createdAt: readDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'title': title,
        'body': body,
        'type': type,
        'read': read,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}

/// Tin nhan giua chu tro va nguoi thue
/// (sub-collection `chats/{chatId}/messages`).
class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.createdAt,
  });

  factory ChatMessage.fromMap(String id, Map<String, dynamic> map) {
    return ChatMessage(
      id: id,
      senderId: map['senderId'] as String? ?? '',
      text: map['text'] as String? ?? '',
      createdAt: readDate(map['createdAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'senderId': senderId,
        'text': text,
        'createdAt': Timestamp.fromDate(createdAt),
      };
}
