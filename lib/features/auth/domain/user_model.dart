import 'package:cloud_firestore/cloud_firestore.dart';
import '../../subscription/domain/subscription_model.dart';

class UserModel {
  final String uid;
  final String name;
  final String? phone;
  final String? email;
  final String role;
  final String? managerId;
  final String? adminId;
  final String? fcmToken;
  final DateTime createdAt;
  final String status;
  final String? profileImageUrl;
  final String? pinHash;
  final int failedLoginAttempts;
  final DateTime? lockedUntil;
  final String subscriptionPlan;
  final DateTime? subscriptionEndDate;
  final String? telegramChatId;
  final bool telegramNotifications;
  final String? telegramBotToken;
  final String? telegramBotUsername;

  UserModel({
    required this.uid,
    required this.name,
    this.phone,
    this.email,
    required this.role,
    this.managerId,
    this.adminId,
    this.fcmToken,
    required this.createdAt,
    this.status = 'active',
    this.profileImageUrl,
    this.pinHash,
    this.failedLoginAttempts = 0,
    this.lockedUntil,
    this.subscriptionPlan = 'free',
    this.subscriptionEndDate,
    this.telegramChatId,
    this.telegramNotifications = false,
    this.telegramBotToken,
    this.telegramBotUsername,
  });

  bool get isAdmin => role == 'admin';
  bool get isManager => role == 'manager';
  bool get isWorker => role == 'worker';
  bool get isActive => status == 'active';

  SubscriptionPlan get subscription {
    return SubscriptionPlan.values.firstWhere(
      (p) => p.name == subscriptionPlan,
      orElse: () => SubscriptionPlan.free,
    );
  }

  SubscriptionFeatures get subscriptionFeatures {
    return SubscriptionFeatures.fromPlan(subscription);
  }

  SubscriptionPlanInfo get subscriptionInfo {
    return SubscriptionPlanInfo.getPlanInfo(subscription);
  }

  bool get hasActiveSubscription {
    if (subscriptionPlan == 'free') return true;
    if (subscriptionEndDate == null) return false;
    return DateTime.now().isBefore(subscriptionEndDate!);
  }

  bool get isSubscriptionExpired {
    if (subscriptionPlan == 'free') return false;
    if (subscriptionEndDate == null) return true;
    return DateTime.now().isAfter(subscriptionEndDate!);
  }

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      name: data['name'] ?? '',
      phone: data['phone'],
      email: data['email'],
      role: data['role'] ?? 'worker',
      managerId: data['managerId'],
      adminId: data['adminId'],
      fcmToken: data['fcmToken'],
      createdAt: _parseDateTime(data['createdAt']),
      status: data['status'] ?? 'active',
      profileImageUrl: data['profileImageUrl'],
      pinHash: data['pinHash'],
      failedLoginAttempts: data['failedLoginAttempts'] ?? 0,
      lockedUntil: _parseDateTimeNullable(data['lockedUntil']),
      subscriptionPlan: data['subscriptionPlan'] ?? 'free',
      subscriptionEndDate: _parseDateTimeNullable(data['subscriptionEndDate']),
      telegramChatId: data['telegramChatId'],
      telegramNotifications: data['telegramNotifications'] ?? false,
      telegramBotToken: data['telegramBotToken'],
      telegramBotUsername: data['telegramBotUsername'],
    );
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (_) {
        return DateTime.now();
      }
    }
    return DateTime.now();
  }

  static DateTime? _parseDateTimeNullable(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  factory UserModel.fromMap(Map<String, dynamic> data, String id) {
    return UserModel(
      uid: id,
      name: data['name'] ?? '',
      phone: data['phone'],
      email: data['email'],
      role: data['role'] ?? 'worker',
      managerId: data['managerId'],
      adminId: data['adminId'],
      fcmToken: data['fcmToken'],
      createdAt: _parseDateTime(data['createdAt']),
      status: data['status'] ?? 'active',
      profileImageUrl: data['profileImageUrl'],
      pinHash: data['pinHash'],
      failedLoginAttempts: data['failedLoginAttempts'] ?? 0,
      lockedUntil: _parseDateTimeNullable(data['lockedUntil']),
      subscriptionPlan: data['subscriptionPlan'] ?? 'free',
      subscriptionEndDate: _parseDateTimeNullable(data['subscriptionEndDate']),
      telegramChatId: data['telegramChatId'],
      telegramNotifications: data['telegramNotifications'] ?? false,
      telegramBotToken: data['telegramBotToken'],
      telegramBotUsername: data['telegramBotUsername'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'name': name,
      'phone': phone,
      'email': email,
      'role': role,
      'managerId': managerId,
      'adminId': adminId,
      'fcmToken': fcmToken,
      'createdAt': Timestamp.fromDate(createdAt),
      'status': status,
      'profileImageUrl': profileImageUrl,
      'pinHash': pinHash,
      'failedLoginAttempts': failedLoginAttempts,
      'lockedUntil':
          lockedUntil != null ? Timestamp.fromDate(lockedUntil!) : null,
      'subscriptionPlan': subscriptionPlan,
      'subscriptionEndDate': subscriptionEndDate != null
          ? Timestamp.fromDate(subscriptionEndDate!)
          : null,
      'telegramChatId': telegramChatId,
      'telegramNotifications': telegramNotifications,
      'telegramBotToken': telegramBotToken,
      'telegramBotUsername': telegramBotUsername,
    };
  }

  UserModel copyWith({
    String? uid,
    String? name,
    String? phone,
    String? email,
    String? role,
    String? managerId,
    String? adminId,
    String? fcmToken,
    DateTime? createdAt,
    String? status,
    String? profileImageUrl,
    String? pinHash,
    int? failedLoginAttempts,
    DateTime? lockedUntil,
    String? subscriptionPlan,
    DateTime? subscriptionEndDate,
    String? telegramChatId,
    bool? telegramNotifications,
    String? telegramBotToken,
    String? telegramBotUsername,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      role: role ?? this.role,
      managerId: managerId ?? this.managerId,
      adminId: adminId ?? this.adminId,
      fcmToken: fcmToken ?? this.fcmToken,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      pinHash: pinHash ?? this.pinHash,
      failedLoginAttempts: failedLoginAttempts ?? this.failedLoginAttempts,
      lockedUntil: lockedUntil ?? this.lockedUntil,
      subscriptionPlan: subscriptionPlan ?? this.subscriptionPlan,
      subscriptionEndDate: subscriptionEndDate ?? this.subscriptionEndDate,
      telegramChatId: telegramChatId ?? this.telegramChatId,
      telegramNotifications:
          telegramNotifications ?? this.telegramNotifications,
      telegramBotToken: telegramBotToken ?? this.telegramBotToken,
      telegramBotUsername: telegramBotUsername ?? this.telegramBotUsername,
    );
  }

  @override
  String toString() {
    return 'UserModel(uid: $uid, name: $name, role: $role, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel && other.uid == uid;
  }

  @override
  int get hashCode => uid.hashCode;
}
