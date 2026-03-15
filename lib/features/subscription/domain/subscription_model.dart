import 'package:cloud_firestore/cloud_firestore.dart';

enum SubscriptionPlan {
  free,
  basic,
  pro,
  enterprise,
}

class SubscriptionFeatures {
  final int maxWorkers;
  final int maxTasks;
  final bool advancedReports;
  final bool prioritySupport;
  final bool customBranding;
  final bool apiAccess;
  final bool bulkTaskAssignment;
  final bool exportData;
  final bool chatFeature;
  final bool fileAttachments;

  const SubscriptionFeatures({
    required this.maxWorkers,
    required this.maxTasks,
    required this.advancedReports,
    required this.prioritySupport,
    required this.customBranding,
    required this.apiAccess,
    required this.bulkTaskAssignment,
    required this.exportData,
    required this.chatFeature,
    required this.fileAttachments,
  });

  static const free = SubscriptionFeatures(
    maxWorkers: 5,
    maxTasks: 50,
    advancedReports: false,
    prioritySupport: false,
    customBranding: false,
    apiAccess: false,
    bulkTaskAssignment: false,
    exportData: false,
    chatFeature: true,
    fileAttachments: false,
  );

  static const basic = SubscriptionFeatures(
    maxWorkers: 15,
    maxTasks: 200,
    advancedReports: false,
    prioritySupport: false,
    customBranding: false,
    apiAccess: false,
    bulkTaskAssignment: true,
    exportData: true,
    chatFeature: true,
    fileAttachments: true,
  );

  static const pro = SubscriptionFeatures(
    maxWorkers: 50,
    maxTasks: 1000,
    advancedReports: true,
    prioritySupport: true,
    customBranding: false,
    apiAccess: false,
    bulkTaskAssignment: true,
    exportData: true,
    chatFeature: true,
    fileAttachments: true,
  );

  static const enterprise = SubscriptionFeatures(
    maxWorkers: -1, // Unlimited
    maxTasks: -1, // Unlimited
    advancedReports: true,
    prioritySupport: true,
    customBranding: true,
    apiAccess: true,
    bulkTaskAssignment: true,
    exportData: true,
    chatFeature: true,
    fileAttachments: true,
  );

  static SubscriptionFeatures fromPlan(SubscriptionPlan plan) {
    switch (plan) {
      case SubscriptionPlan.free:
        return free;
      case SubscriptionPlan.basic:
        return basic;
      case SubscriptionPlan.pro:
        return pro;
      case SubscriptionPlan.enterprise:
        return enterprise;
    }
  }
}

class SubscriptionPlanInfo {
  final SubscriptionPlan plan;
  final String name;
  final String description;
  final double monthlyPrice;
  final double yearlyPrice;
  final SubscriptionFeatures features;
  final List<String> highlights;

  const SubscriptionPlanInfo({
    required this.plan,
    required this.name,
    required this.description,
    required this.monthlyPrice,
    required this.yearlyPrice,
    required this.features,
    required this.highlights,
  });

  static const List<SubscriptionPlanInfo> allPlans = [
    SubscriptionPlanInfo(
      plan: SubscriptionPlan.free,
      name: 'Free',
      description: 'Perfect for trying out the platform',
      monthlyPrice: 0,
      yearlyPrice: 0,
      features: SubscriptionFeatures.free,
      highlights: [
        'Up to 5 workers',
        'Up to 50 tasks',
        'Basic task management',
        'Chat feature',
      ],
    ),
    SubscriptionPlanInfo(
      plan: SubscriptionPlan.basic,
      name: 'Basic',
      description: 'Great for small teams',
      monthlyPrice: 3999,
      yearlyPrice: 39990,
      features: SubscriptionFeatures.basic,
      highlights: [
        'Up to 15 workers',
        'Up to 200 tasks',
        'File attachments',
        'Export data',
        'Bulk task assignment',
      ],
    ),
    SubscriptionPlanInfo(
      plan: SubscriptionPlan.pro,
      name: 'Pro',
      description: 'Best for growing businesses',
      monthlyPrice: 5499,
      yearlyPrice: 54990,
      features: SubscriptionFeatures.pro,
      highlights: [
        'Up to 50 workers',
        'Up to 1000 tasks',
        'Advanced reports',
        'Priority support',
        'All Basic features',
      ],
    ),
    SubscriptionPlanInfo(
      plan: SubscriptionPlan.enterprise,
      name: 'Enterprise',
      description: 'For large organizations',
      monthlyPrice: 7999,
      yearlyPrice: 79990,
      features: SubscriptionFeatures.enterprise,
      highlights: [
        'Unlimited workers',
        'Unlimited tasks',
        'Custom branding',
        'API access',
        'All Pro features',
      ],
    ),
  ];

  static SubscriptionPlanInfo getPlanInfo(SubscriptionPlan plan) {
    return allPlans.firstWhere((p) => p.plan == plan);
  }
}

class SubscriptionModel {
  final String id;
  final String adminId;
  final SubscriptionPlan plan;
  final DateTime startDate;
  final DateTime? endDate;
  final bool isActive;
  final bool isYearly;
  final double amountPaid;
  final String? transactionId;
  final DateTime createdAt;

  SubscriptionModel({
    required this.id,
    required this.adminId,
    required this.plan,
    required this.startDate,
    this.endDate,
    this.isActive = true,
    this.isYearly = false,
    this.amountPaid = 0,
    this.transactionId,
    required this.createdAt,
  });

  SubscriptionFeatures get features => SubscriptionFeatures.fromPlan(plan);
  SubscriptionPlanInfo get planInfo => SubscriptionPlanInfo.getPlanInfo(plan);

  bool get isExpired {
    if (endDate == null) return false;
    return DateTime.now().isAfter(endDate!);
  }

  int get daysRemaining {
    if (endDate == null) return -1;
    return endDate!.difference(DateTime.now()).inDays;
  }

  factory SubscriptionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SubscriptionModel.fromMap(data, doc.id);
  }

  factory SubscriptionModel.fromMap(Map<String, dynamic> data, String id) {
    return SubscriptionModel(
      id: id,
      adminId: data['adminId'] ?? '',
      plan: SubscriptionPlan.values.firstWhere(
        (p) => p.name == data['plan'],
        orElse: () => SubscriptionPlan.free,
      ),
      startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (data['endDate'] as Timestamp?)?.toDate(),
      isActive: data['isActive'] ?? true,
      isYearly: data['isYearly'] ?? false,
      amountPaid: (data['amountPaid'] ?? 0).toDouble(),
      transactionId: data['transactionId'],
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'adminId': adminId,
      'plan': plan.name,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
      'isActive': isActive,
      'isYearly': isYearly,
      'amountPaid': amountPaid,
      'transactionId': transactionId,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  SubscriptionModel copyWith({
    String? id,
    String? adminId,
    SubscriptionPlan? plan,
    DateTime? startDate,
    DateTime? endDate,
    bool? isActive,
    bool? isYearly,
    double? amountPaid,
    String? transactionId,
    DateTime? createdAt,
  }) {
    return SubscriptionModel(
      id: id ?? this.id,
      adminId: adminId ?? this.adminId,
      plan: plan ?? this.plan,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isActive: isActive ?? this.isActive,
      isYearly: isYearly ?? this.isYearly,
      amountPaid: amountPaid ?? this.amountPaid,
      transactionId: transactionId ?? this.transactionId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  static SubscriptionModel createFree(String adminId) {
    return SubscriptionModel(
      id: '',
      adminId: adminId,
      plan: SubscriptionPlan.free,
      startDate: DateTime.now(),
      endDate: null,
      isActive: true,
      createdAt: DateTime.now(),
    );
  }
}
