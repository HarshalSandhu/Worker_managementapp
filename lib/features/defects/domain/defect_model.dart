import 'package:cloud_firestore/cloud_firestore.dart';

class DefectImage {
  final String url;
  final String name;
  final int? size;

  DefectImage({
    required this.url,
    required this.name,
    this.size,
  });

  factory DefectImage.fromMap(Map<String, dynamic> data) {
    return DefectImage(
      url: data['url'] ?? '',
      name: data['name'] ?? '',
      size: data['size'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'url': url,
      'name': name,
      'size': size,
    };
  }
}

class DefectModel {
  final String id;
  final String taskId;
  final String? taskTitle;
  final String reportedBy;
  final String reportedByName;
  final String? adminId;
  final String description;
  final List<DefectImage> images;
  final String status;
  final String? adminResponse;
  final DateTime createdAt;
  final DateTime updatedAt;

  DefectModel({
    required this.id,
    required this.taskId,
    this.taskTitle,
    required this.reportedBy,
    required this.reportedByName,
    this.adminId,
    required this.description,
    this.images = const [],
    this.status = 'pending',
    this.adminResponse,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPending => status == 'pending';
  bool get isResolved => status == 'resolved';
  bool get isRejected => status == 'rejected';

  factory DefectModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return DefectModel.fromMap(data, doc.id);
  }

  factory DefectModel.fromMap(Map<String, dynamic> data, String id) {
    return DefectModel(
      id: id,
      taskId: data['taskId'] ?? '',
      taskTitle: data['taskTitle'],
      reportedBy: data['reportedBy'] ?? '',
      reportedByName: data['reportedByName'] ?? '',
      adminId: data['adminId'],
      description: data['description'] ?? '',
      images: (data['images'] as List<dynamic>?)
              ?.map((i) => DefectImage.fromMap(i as Map<String, dynamic>))
              .toList() ??
          [],
      status: data['status'] ?? 'pending',
      adminResponse: data['adminResponse'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'taskId': taskId,
      'taskTitle': taskTitle,
      'reportedBy': reportedBy,
      'reportedByName': reportedByName,
      'adminId': adminId,
      'description': description,
      'images': images.map((i) => i.toMap()).toList(),
      'status': status,
      'adminResponse': adminResponse,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  DefectModel copyWith({
    String? id,
    String? taskId,
    String? taskTitle,
    String? reportedBy,
    String? reportedByName,
    String? adminId,
    String? description,
    List<DefectImage>? images,
    String? status,
    String? adminResponse,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DefectModel(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      taskTitle: taskTitle ?? this.taskTitle,
      reportedBy: reportedBy ?? this.reportedBy,
      reportedByName: reportedByName ?? this.reportedByName,
      adminId: adminId ?? this.adminId,
      description: description ?? this.description,
      images: images ?? this.images,
      status: status ?? this.status,
      adminResponse: adminResponse ?? this.adminResponse,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
