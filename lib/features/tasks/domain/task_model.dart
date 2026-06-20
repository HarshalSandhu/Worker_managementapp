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
  final String workerName;
  final String adminName;
  final String adminId;
  final String? assignerId;
  final String? assignerName;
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
  final String? requestedByName;
  final DateTime? requestedAt;

  // Scheduling fields
  final DateTime? scheduledAt;
  final bool isRecurring;
  final String? recurringType; // 'daily', 'weekly', 'monthly'
  final DateTime? recurringEndDate;
  final String? parentTaskId; // For recurring tasks, links to original

  // Ticket linking field
  final String? defectId; // Links task to a ticket/defect

  // Approval history
  final List<Map<String, dynamic>> approvalHistory;

  TaskModel({
    required this.id,
    required this.title,
    required this.description,
    required this.workerName,
    required this.adminName,
    required this.adminId,
    this.status = 'in_progress',
    this.priority = 'medium',
    this.priorityOrder = 0,
    this.deadline,
    this.attachments = const [],
    required this.createdAt,
    required this.updatedAt,
    this.requestedStatus,
    this.requestReason,
    this.requestedByName,
    this.requestedAt,
    this.scheduledAt,
    this.isRecurring = false,
    this.recurringType,
    this.recurringEndDate,
    this.parentTaskId,
    this.defectId,
    this.assignerId,
    this.assignerName,
    this.approvalHistory = const [],
  });

  bool get isPending => status == 'pending';
  bool get isInProgress => status == 'in_progress';
  bool get isCompleted => status == 'completed';
  bool get isScheduled => status == 'scheduled';
  bool get isWaitingForApproval => status == 'waiting_for_approval';
  bool get isActive =>
      status == 'in_progress' ||
      status == 'waiting_for_approval' ||
      status == 'completed';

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
    return difference.inHours <= 24 &&
        difference.isNegative == false &&
        !isCompleted;
  }

  bool get hasStatusChangeRequest =>
      requestedStatus != null && requestedStatus!.isNotEmpty;

  factory TaskModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TaskModel.fromMap(data, doc.id);
  }

  factory TaskModel.fromMap(Map<String, dynamic> data, String id) {
    return TaskModel(
      id: id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      workerName: data['workerName'] ?? data['assignedToName'] ?? '',
      adminName: data['adminName'] ?? data['assignedByName'] ?? '',
      adminId: data['adminId'] ?? '',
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
      requestedByName: data['requestedByName'],
      requestedAt: (data['requestedAt'] as Timestamp?)?.toDate(),
      scheduledAt: (data['scheduledAt'] as Timestamp?)?.toDate(),
      isRecurring: data['isRecurring'] ?? false,
      recurringType: data['recurringType'],
      recurringEndDate: (data['recurringEndDate'] as Timestamp?)?.toDate(),
      parentTaskId: data['parentTaskId'],
      defectId: data['defectId'],
      assignerId: data['assignerId'],
      assignerName: data['assignerName'],
      approvalHistory: (data['approvalHistory'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'workerName': workerName,
      'adminName': adminName,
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
      'requestedByName': requestedByName,
      'requestedAt':
          requestedAt != null ? Timestamp.fromDate(requestedAt!) : null,
      'scheduledAt':
          scheduledAt != null ? Timestamp.fromDate(scheduledAt!) : null,
      'isRecurring': isRecurring,
      'recurringType': recurringType,
      'recurringEndDate': recurringEndDate != null
          ? Timestamp.fromDate(recurringEndDate!)
          : null,
      'parentTaskId': parentTaskId,
      'defectId': defectId,
      'assignerId': assignerId,
      'assignerName': assignerName,
      'approvalHistory': approvalHistory,
    };
  }

  TaskModel copyWith({
    String? id,
    String? title,
    String? description,
    String? workerName,
    String? adminName,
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
    String? requestedByName,
    DateTime? requestedAt,
    DateTime? scheduledAt,
    bool? isRecurring,
    String? recurringType,
    DateTime? recurringEndDate,
    String? parentTaskId,
    String? defectId,
    String? assignerId,
    String? assignerName,
    List<Map<String, dynamic>>? approvalHistory,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      workerName: workerName ?? this.workerName,
      adminName: adminName ?? this.adminName,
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
      requestedByName: requestedByName ?? this.requestedByName,
      requestedAt: requestedAt ?? this.requestedAt,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      isRecurring: isRecurring ?? this.isRecurring,
      recurringType: recurringType ?? this.recurringType,
      recurringEndDate: recurringEndDate ?? this.recurringEndDate,
      parentTaskId: parentTaskId ?? this.parentTaskId,
      defectId: defectId ?? this.defectId,
      assignerId: assignerId ?? this.assignerId,
      assignerName: assignerName ?? this.assignerName,
      approvalHistory: approvalHistory ?? this.approvalHistory,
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
