import 'package:cloud_firestore/cloud_firestore.dart';

class TaskAttachment {
  final String url;
  final String name;
  final String type;
  final int? size;

  TaskAttachment({
    required this.url,
    required this.name,
    required this.type,
    this.size,
  });

  factory TaskAttachment.fromMap(Map<String, dynamic> data) {
    return TaskAttachment(
      url: data['url'] ?? '',
      name: data['name'] ?? '',
      type: data['type'] ?? '',
      size: data['size'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'url': url,
      'name': name,
      'type': type,
      'size': size,
    };
  }
}

class TaskModel {
  final String id;
  final String title;
  final String description;
  final String assignedTo;
  final String? assignedToName;
  final String assignedBy;
  final String? assignedByName;
  final String? adminId;
  final String status;
  final String priority;
  final int priorityOrder;
  final DateTime? deadline;
  final List<TaskAttachment> attachments;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  // Status change request fields
  final String? requestedStatus;
  final String? requestReason;
  final String? requestedBy;
  final String? requestedByName;
  final DateTime? requestedAt;

  TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.assignedTo,
    this.assignedToName,
    required this.assignedBy,
    this.assignedByName,
    this.adminId,
    this.status = 'pending',
    this.priority = 'medium',
    this.priorityOrder = 0,
    this.deadline,
    this.attachments = const [],
    required this.createdAt,
    required this.updatedAt,
    this.requestedStatus,
    this.requestReason,
    this.requestedBy,
    this.requestedByName,
    this.requestedAt,
  });

  bool get isPending => status == 'pending';
  bool get isInProgress => status == 'in_progress';
  bool get isCompleted => status == 'completed';
  
  bool get isHighPriority => priority == 'high';
  bool get isMediumPriority => priority == 'medium';
  bool get isLowPriority => priority == 'low';
  
  int get priorityValue {
    switch (priority) {
      case 'high':
        return 3;
      case 'medium':
        return 2;
      case 'low':
        return 1;
      default:
        return 2;
    }
  }
  
  bool get isOverdue {
    if (deadline == null) return false;
    return deadline!.isBefore(DateTime.now()) && !isCompleted;
  }
  
  bool get isDueSoon {
    if (deadline == null) return false;
    final now = DateTime.now();
    final difference = deadline!.difference(now);
    return difference.inHours <= 24 && difference.isNegative == false && !isCompleted;
  }

  bool get hasStatusChangeRequest => requestedStatus != null && requestedStatus!.isNotEmpty;

  factory TaskModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TaskModel.fromMap(data, doc.id);
  }

  factory TaskModel.fromMap(Map<String, dynamic> data, String id) {
    return TaskModel(
      id: id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      assignedTo: data['assignedTo'] ?? '',
      assignedToName: data['assignedToName'],
      assignedBy: data['assignedBy'] ?? '',
      assignedByName: data['assignedByName'],
      adminId: data['adminId'],
      status: data['status'] ?? 'pending',
      priority: data['priority'] ?? 'medium',
      priorityOrder: data['priorityOrder'] ?? 0,
      deadline: (data['deadline'] as Timestamp?)?.toDate(),
      attachments: (data['attachments'] as List<dynamic>?)
              ?.map((a) => TaskAttachment.fromMap(a as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      requestedStatus: data['requestedStatus'],
      requestReason: data['requestReason'],
      requestedBy: data['requestedBy'],
      requestedByName: data['requestedByName'],
      requestedAt: (data['requestedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'assignedTo': assignedTo,
      'assignedToName': assignedToName,
      'assignedBy': assignedBy,
      'assignedByName': assignedByName,
      'adminId': adminId,
      'status': status,
      'priority': priority,
      'priorityOrder': priorityOrder,
      'deadline': deadline != null ? Timestamp.fromDate(deadline!) : null,
      'attachments': attachments.map((a) => a.toMap()).toList(),
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'requestedStatus': requestedStatus,
      'requestReason': requestReason,
      'requestedBy': requestedBy,
      'requestedByName': requestedByName,
      'requestedAt': requestedAt != null ? Timestamp.fromDate(requestedAt!) : null,
    };
  }

  TaskModel copyWith({
    String? id,
    String? title,
    String? description,
    String? assignedTo,
    String? assignedToName,
    String? assignedBy,
    String? assignedByName,
    String? adminId,
    String? status,
    String? priority,
    int? priorityOrder,
    DateTime? deadline,
    List<TaskAttachment>? attachments,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? requestedStatus,
    String? requestReason,
    String? requestedBy,
    String? requestedByName,
    DateTime? requestedAt,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      assignedTo: assignedTo ?? this.assignedTo,
      assignedToName: assignedToName ?? this.assignedToName,
      assignedBy: assignedBy ?? this.assignedBy,
      assignedByName: assignedByName ?? this.assignedByName,
      adminId: adminId ?? this.adminId,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      priorityOrder: priorityOrder ?? this.priorityOrder,
      deadline: deadline ?? this.deadline,
      attachments: attachments ?? this.attachments,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      requestedStatus: requestedStatus ?? this.requestedStatus,
      requestReason: requestReason ?? this.requestReason,
      requestedBy: requestedBy ?? this.requestedBy,
      requestedByName: requestedByName ?? this.requestedByName,
      requestedAt: requestedAt ?? this.requestedAt,
    );
  }

  @override
  String toString() {
    return 'TaskModel(id: $id, title: $title, status: $status, priority: $priority)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TaskModel && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}
