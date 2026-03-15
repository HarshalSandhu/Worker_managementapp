import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType {
  taskAssigned,
  taskUpdated,
  taskDeadline,
  newComment,
  statusChange,
  general,
}

class NotificationModel {
  final String id;
  final String userId;
  final String title;
  final String body;
  final String? taskId;
  final NotificationType type;
  final bool read;
  final DateTime createdAt;
  final Map<String, dynamic>? data;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    this.taskId,
    this.type = NotificationType.general,
    this.read = false,
    required this.createdAt,
    this.data,
  });

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationModel.fromMap(data, doc.id);
  }

  factory NotificationModel.fromMap(Map<String, dynamic> data, String id) {
    return NotificationModel(
      id: id,
      userId: data['userId'] ?? '',
      title: data['title'] ?? '',
      body: data['body'] ?? '',
      taskId: data['taskId'],
      type: _parseType(data['type']),
      read: data['read'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      data: data['data'] as Map<String, dynamic>?,
    );
  }

  static NotificationType _parseType(String? type) {
    switch (type) {
      case 'task_assigned':
        return NotificationType.taskAssigned;
      case 'task_updated':
        return NotificationType.taskUpdated;
      case 'task_deadline':
        return NotificationType.taskDeadline;
      case 'new_comment':
        return NotificationType.newComment;
      case 'status_change':
        return NotificationType.statusChange;
      default:
        return NotificationType.general;
    }
  }

  String _typeToString() {
    switch (type) {
      case NotificationType.taskAssigned:
        return 'task_assigned';
      case NotificationType.taskUpdated:
        return 'task_updated';
      case NotificationType.taskDeadline:
        return 'task_deadline';
      case NotificationType.newComment:
        return 'new_comment';
      case NotificationType.statusChange:
        return 'status_change';
      case NotificationType.general:
        return 'general';
    }
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'body': body,
      'taskId': taskId,
      'type': _typeToString(),
      'read': read,
      'createdAt': Timestamp.fromDate(createdAt),
      'data': data,
    };
  }

  NotificationModel copyWith({
    String? id,
    String? userId,
    String? title,
    String? body,
    String? taskId,
    NotificationType? type,
    bool? read,
    DateTime? createdAt,
    Map<String, dynamic>? data,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      body: body ?? this.body,
      taskId: taskId ?? this.taskId,
      type: type ?? this.type,
      read: read ?? this.read,
      createdAt: createdAt ?? this.createdAt,
      data: data ?? this.data,
    );
  }

  @override
  String toString() {
    return 'NotificationModel(id: $id, title: $title, read: $read)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NotificationModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
