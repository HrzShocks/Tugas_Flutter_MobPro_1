import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String? id;
  final String recipientId;
  final String senderId;
  final String title;
  final String description;
  final String type; // 'tugas_baru', 'tugas_dikumpulkan', 'tugas_dinilai'
  final String? relatedTaskId;
  final bool isRead;
  final DateTime createdAt;

  const NotificationModel({
    this.id,
    required this.recipientId,
    required this.senderId,
    required this.title,
    required this.description,
    required this.type,
    this.relatedTaskId,
    this.isRead = false,
    required this.createdAt,
  });

  factory NotificationModel.fromFirestore(
    Map<String, dynamic> data,
    String id,
  ) {
    final rawCreatedAt = data['created_at'];
    final createdAt = rawCreatedAt is Timestamp
        ? rawCreatedAt.toDate()
        : (rawCreatedAt is DateTime ? rawCreatedAt : DateTime.now());

    return NotificationModel(
      id: id,
      recipientId: (data['recipient_id'] ?? '').toString(),
      senderId: (data['sender_id'] ?? '').toString(),
      title: (data['title'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      type: (data['type'] ?? 'info').toString(),
      relatedTaskId: data['related_task_id']?.toString(),
      isRead: data['is_read'] == true,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'recipient_id': recipientId,
      'sender_id': senderId,
      'title': title,
      'description': description,
      'type': type,
      if (relatedTaskId != null && relatedTaskId!.isNotEmpty)
        'related_task_id': relatedTaskId,
      'is_read': isRead,
      'created_at': FieldValue.serverTimestamp(),
    };
  }

  /// Format waktu relatif dalam Bahasa Indonesia (mis. "5 menit yang lalu").
  String get relativeTime {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit yang lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam yang lalu';
    if (diff.inDays < 7) return '${diff.inDays} hari yang lalu';
    final day = createdAt.day.toString().padLeft(2, '0');
    final month = createdAt.month.toString().padLeft(2, '0');
    return '$day/$month/${createdAt.year}';
  }
}
