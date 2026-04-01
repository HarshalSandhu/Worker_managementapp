import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../core/constants/app_constants.dart';
import '../features/auth/domain/user_model.dart';
import '../features/tasks/domain/task_model.dart';
import '../features/tasks/domain/comment_model.dart';
import '../features/notifications/domain/notification_model.dart';
import '../features/defects/domain/defect_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();

  CollectionReference get _usersCollection =>
      _firestore.collection(AppConstants.usersCollection);

  CollectionReference get _tasksCollection =>
      _firestore.collection(AppConstants.tasksCollection);

  CollectionReference _commentsCollection(String taskId) =>
      _tasksCollection.doc(taskId).collection(AppConstants.commentsCollection);

  CollectionReference _notificationsCollection(String userId) =>
      _usersCollection
          .doc(userId)
          .collection(AppConstants.notificationsCollection);

  CollectionReference get _defectsCollection =>
      _firestore.collection('defects');

  // ========== User Operations ==========

  Future<UserModel?> getUser(String userId) async {
    final doc = await _usersCollection.doc(userId).get();
    if (doc.exists) {
      return UserModel.fromFirestore(doc);
    }
    return null;
  }

  Stream<UserModel?> userStream(String userId) {
    return _usersCollection.doc(userId).snapshots().map((doc) {
      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
      return null;
    });
  }

  Future<List<UserModel>> getUsers(
      {String? role, String? managerId, String? adminId}) async {
    Query query = _usersCollection;

    if (role != null) {
      query = query.where('role', isEqualTo: role);
    }
    if (managerId != null) {
      query = query.where('managerId', isEqualTo: managerId);
    }
    if (adminId != null) {
      query = query.where('adminId', isEqualTo: adminId);
    }

    final snapshot = await query.get();
    return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
  }

  Stream<List<UserModel>> usersStream(
      {String? role, String? managerId, String? adminId}) {
    debugPrint(
        'usersStream: role=$role, managerId=$managerId, adminId=$adminId');

    Query query = _usersCollection;

    if (role != null) {
      query = query.where('role', isEqualTo: role);
    }
    if (managerId != null) {
      query = query.where('managerId', isEqualTo: managerId);
    }
    if (adminId != null) {
      query = query.where('adminId', isEqualTo: adminId);
    }

    return query.snapshots().map((snapshot) {
      debugPrint('usersStream: Got ${snapshot.docs.length} users');
      return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
    });
  }

  Future<void> createUser(UserModel user) async {
    await _usersCollection.doc(user.uid).set(user.toFirestore());
  }

  Future<void> updateUser(String userId, Map<String, dynamic> data) async {
    await _usersCollection.doc(userId).update(data);
  }

  Future<void> deleteUser(String userId) async {
    await _usersCollection.doc(userId).delete();
  }

  Future<List<UserModel>> getWorkers(
      {String? managerId, String? adminId}) async {
    return getUsers(role: 'worker', managerId: managerId, adminId: adminId);
  }

  Stream<List<UserModel>> workersStream({String? managerId, String? adminId}) {
    return usersStream(role: 'worker', managerId: managerId, adminId: adminId);
  }

  Future<List<UserModel>> getManagers({String? adminId}) async {
    return getUsers(role: 'manager', adminId: adminId);
  }

  // ========== Task Operations ==========

  Future<TaskModel?> getTask(String taskId) async {
    final doc = await _tasksCollection.doc(taskId).get();
    if (doc.exists) {
      return TaskModel.fromFirestore(doc);
    }
    return null;
  }

  Stream<TaskModel?> taskStream(String taskId) {
    return _tasksCollection.doc(taskId).snapshots().map((doc) {
      if (doc.exists) {
        return TaskModel.fromFirestore(doc);
      }
      return null;
    });
  }

  Future<List<TaskModel>> getTasks({
    String? workerName,
    String? adminName,
    String? status,
    String? priority,
    String? adminId,
    DateTime? deadlineBefore,
    DateTime? deadlineAfter,
    int? limit,
  }) async {
    Query query = _tasksCollection.orderBy('createdAt', descending: true);

    if (workerName != null) {
      query = query.where('workerName', isEqualTo: workerName);
    }
    if (adminName != null) {
      query = query.where('adminName', isEqualTo: adminName);
    }
    if (status != null) {
      query = query.where('status', isEqualTo: status);
    }
    if (priority != null) {
      query = query.where('priority', isEqualTo: priority);
    }
    if (adminId != null) {
      query = query.where('adminId', isEqualTo: adminId);
    }
    if (limit != null) {
      query = query.limit(limit);
    }

    final snapshot = await query.get();
    var tasks =
        snapshot.docs.map((doc) => TaskModel.fromFirestore(doc)).toList();

    if (deadlineBefore != null) {
      tasks = tasks
          .where(
              (t) => t.deadline != null && t.deadline!.isBefore(deadlineBefore))
          .toList();
    }
    if (deadlineAfter != null) {
      tasks = tasks
          .where(
              (t) => t.deadline != null && t.deadline!.isAfter(deadlineAfter))
          .toList();
    }

    return tasks;
  }

  Stream<List<TaskModel>> tasksStream({
    String? workerName,
    String? adminName,
    String? status,
    String? adminId,
  }) {
    Query query = _tasksCollection.orderBy('createdAt', descending: true);

    if (adminName != null) {
      query = query.where('adminName', isEqualTo: adminName);
    }
    if (status != null) {
      query = query.where('status', isEqualTo: status);
    }
    if (adminId != null) {
      query = query.where('adminId', isEqualTo: adminId);
    }

    return query.snapshots().map((snapshot) {
      var tasks =
          snapshot.docs.map((doc) => TaskModel.fromFirestore(doc)).toList();

      // Filter by workerName (including legacy assignedToName)
      if (workerName != null) {
        tasks = tasks
            .where((t) =>
                t.workerName == workerName ||
                (t.workerName.isEmpty && t.adminName == workerName))
            .toList();
      }

      return tasks;
    });
  }

  Stream<List<TaskModel>> workerTasksStream({
    required String workerName,
    String? status,
  }) {
    Query query = _tasksCollection.orderBy('createdAt', descending: true);

    if (status != null) {
      query = query.where('status', isEqualTo: status);
    }

    return query.snapshots().map((snapshot) {
      var tasks =
          snapshot.docs.map((doc) => TaskModel.fromFirestore(doc)).toList();

      // Filter by workerName (including legacy assignedToName for backward compatibility)
      tasks = tasks
          .where((t) =>
                  t.workerName == workerName ||
                  t.adminName == workerName // legacy support
              )
          .toList();

      return tasks;
    });
  }

  Stream<List<TaskModel>> allTasksStream({required String adminId}) {
    debugPrint('allTasksStream: Querying tasks with adminId = $adminId');

    return _tasksCollection
        .where('adminId', isEqualTo: adminId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      debugPrint('allTasksStream: Got ${snapshot.docs.length} tasks');
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        debugPrint('  Task ${doc.id}: adminId = ${data['adminId']}');
      }
      return snapshot.docs.map((doc) => TaskModel.fromFirestore(doc)).toList();
    });
  }

  Future<String> createTask(TaskModel task) async {
    final id = task.id.isEmpty ? _uuid.v4() : task.id;
    final taskWithId = task.copyWith(id: id);
    final firestoreData = taskWithId.toFirestore();

    debugPrint('createTask: Creating task with id = $id');
    debugPrint('createTask: adminId in task = ${firestoreData['adminId']}');

    await _tasksCollection.doc(id).set(firestoreData);
    return id;
  }

  Future<void> updateTask(String taskId, Map<String, dynamic> data) async {
    data['updatedAt'] = Timestamp.fromDate(DateTime.now());

    // Convert DateTime values to Timestamp
    data.forEach((key, value) {
      if (value is DateTime) {
        data[key] = Timestamp.fromDate(value);
      }
    });

    await _tasksCollection.doc(taskId).update(data);
  }

  Future<void> updateTaskStatus(String taskId, String status) async {
    await updateTask(taskId, {'status': status});
  }

  Future<void> approveTask(String taskId, String adminName) async {
    final taskDoc = await _tasksCollection.doc(taskId).get();
    final taskData = taskDoc.data() as Map<String, dynamic>?;

    if (taskData == null) return;

    // Get existing approval history
    List<Map<String, dynamic>> history = [];
    if (taskData['approvalHistory'] != null) {
      history = List<Map<String, dynamic>>.from(
          (taskData['approvalHistory'] as List)
              .map((e) => Map<String, dynamic>.from(e)));
    }

    // Add approval record
    history.add({
      'action': 'approved',
      'by': adminName,
      'at': DateTime.now().toIso8601String(),
    });

    await _tasksCollection.doc(taskId).update({
      'status': 'completed',
      'approvalHistory': history,
      'updatedAt': DateTime.now(),
    });
  }

  Future<void> rejectTask(
      String taskId, String adminName, String reason) async {
    final taskDoc = await _tasksCollection.doc(taskId).get();
    final taskData = taskDoc.data() as Map<String, dynamic>?;

    if (taskData == null) return;

    // Get existing approval history
    List<Map<String, dynamic>> history = [];
    if (taskData['approvalHistory'] != null) {
      history = List<Map<String, dynamic>>.from(
          (taskData['approvalHistory'] as List)
              .map((e) => Map<String, dynamic>.from(e)));
    }

    // Add rejection record
    history.add({
      'action': 'rejected',
      'by': adminName,
      'at': DateTime.now().toIso8601String(),
      'reason': reason,
    });

    await _tasksCollection.doc(taskId).update({
      'status': 'in_progress',
      'approvalHistory': history,
      'requestReason': reason,
      'updatedAt': DateTime.now(),
    });
  }

  Future<void> deleteTask(String taskId) async {
    final commentsSnapshot = await _commentsCollection(taskId).get();
    final batch = _firestore.batch();

    for (var doc in commentsSnapshot.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_tasksCollection.doc(taskId));

    await batch.commit();
  }

  Future<Map<String, int>> getTaskStatusCounts(
      {String? adminName, String? adminId}) async {
    final tasks = await getTasks(adminName: adminName, adminId: adminId);

    return {
      'pending': tasks.where((t) => t.status == 'pending').length,
      'in_progress': tasks.where((t) => t.status == 'in_progress').length,
      'completed': tasks.where((t) => t.status == 'completed').length,
      'total': tasks.length,
      'overdue': tasks.where((t) => t.isOverdue).length,
    };
  }

  // ========== Comment Operations ==========

  Stream<List<CommentModel>> commentsStream(String taskId) {
    return _commentsCollection(taskId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CommentModel.fromFirestore(doc))
            .toList());
  }

  Future<List<CommentModel>> getComments(String taskId) async {
    final snapshot = await _commentsCollection(taskId)
        .orderBy('createdAt', descending: false)
        .get();
    return snapshot.docs.map((doc) => CommentModel.fromFirestore(doc)).toList();
  }

  Future<String> addComment(CommentModel comment) async {
    final id = comment.id.isEmpty ? _uuid.v4() : comment.id;
    final commentWithId = comment.copyWith(id: id);
    await _commentsCollection(comment.taskId)
        .doc(id)
        .set(commentWithId.toFirestore());
    return id;
  }

  Future<void> deleteComment(String taskId, String commentId) async {
    await _commentsCollection(taskId).doc(commentId).delete();
  }

  // ========== Notification Operations ==========

  Stream<List<NotificationModel>> notificationsStream(String userId) {
    return _notificationsCollection(userId)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => NotificationModel.fromFirestore(doc))
            .toList());
  }

  Future<List<NotificationModel>> getNotifications(String userId,
      {int limit = 50}) async {
    final snapshot = await _notificationsCollection(userId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();
    return snapshot.docs
        .map((doc) => NotificationModel.fromFirestore(doc))
        .toList();
  }

  Stream<int> unreadNotificationsCountStream(String userId) {
    return _notificationsCollection(userId)
        .where('read', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  Future<String> createNotification(NotificationModel notification) async {
    final id = notification.id.isEmpty ? _uuid.v4() : notification.id;
    final notificationWithId = notification.copyWith(id: id);
    await _notificationsCollection(notification.userId)
        .doc(id)
        .set(notificationWithId.toFirestore());
    return id;
  }

  Future<void> markNotificationAsRead(
      String userId, String notificationId) async {
    await _notificationsCollection(userId)
        .doc(notificationId)
        .update({'read': true});
  }

  Future<void> markAllNotificationsAsRead(String userId) async {
    final snapshot = await _notificationsCollection(userId)
        .where('read', isEqualTo: false)
        .get();

    final batch = _firestore.batch();
    for (var doc in snapshot.docs) {
      batch.update(doc.reference, {'read': true});
    }
    await batch.commit();
  }

  Future<void> deleteNotification(String userId, String notificationId) async {
    await _notificationsCollection(userId).doc(notificationId).delete();
  }

  // ========== Analytics / Reports ==========

  Future<Map<String, dynamic>> getWorkerPerformance(
    String workerName, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final tasks = await getTasks(workerName: workerName);

    var filteredTasks = tasks;
    if (startDate != null) {
      filteredTasks =
          filteredTasks.where((t) => t.createdAt.isAfter(startDate)).toList();
    }
    if (endDate != null) {
      filteredTasks =
          filteredTasks.where((t) => t.createdAt.isBefore(endDate)).toList();
    }

    final completed = filteredTasks.where((t) => t.isCompleted).length;
    final total = filteredTasks.length;
    final overdue = filteredTasks.where((t) => t.isOverdue).length;
    final onTime = filteredTasks
        .where((t) =>
            t.isCompleted &&
            t.deadline != null &&
            t.updatedAt.isBefore(t.deadline!))
        .length;

    return {
      'totalTasks': total,
      'completed': completed,
      'pending': filteredTasks.where((t) => t.isPending).length,
      'inProgress': filteredTasks.where((t) => t.isInProgress).length,
      'overdue': overdue,
      'completionRate': total > 0 ? (completed / total * 100).round() : 0,
      'onTimeRate': completed > 0 ? (onTime / completed * 100).round() : 0,
    };
  }

  Future<Map<String, dynamic>> getTeamStats(
      {String? adminName, String? adminId}) async {
    final tasks = adminName != null
        ? await getTasks(adminName: adminName, adminId: adminId)
        : await getTasks(adminId: adminId);
    final workers =
        adminId != null ? await getWorkers(adminId: adminId) : <UserModel>[];

    return {
      'totalTasks': tasks.length,
      'totalWorkers': workers.length,
      'activeWorkers': workers.where((w) => w.isActive).length,
      'pending': tasks.where((t) => t.isPending).length,
      'inProgress': tasks.where((t) => t.isInProgress).length,
      'completed': tasks.where((t) => t.isCompleted).length,
      'overdue': tasks.where((t) => t.isOverdue).length,
      'highPriority':
          tasks.where((t) => t.isHighPriority && !t.isCompleted).length,
    };
  }

  // ========== Data Migration ==========

  /// Migrates all users and tasks without adminId to the specified admin
  /// This is a one-time operation for existing data
  Future<Map<String, int>> migrateDataToAdmin(String adminId) async {
    int usersUpdated = 0;
    int tasksUpdated = 0;

    // Migrate users (workers and managers) without adminId
    final usersSnapshot = await _usersCollection
        .where('role', whereIn: ['worker', 'manager']).get();

    final batch1 = _firestore.batch();
    for (final doc in usersSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['adminId'] == null) {
        batch1.update(doc.reference, {'adminId': adminId});

        // Also set managerId if not set (for workers)
        if (data['role'] == 'worker' && data['managerId'] == null) {
          batch1.update(doc.reference, {'managerId': adminId});
        }
        usersUpdated++;
      }
    }
    if (usersUpdated > 0) {
      await batch1.commit();
    }

    // Migrate tasks without adminId
    final tasksSnapshot = await _tasksCollection.get();

    final batch2 = _firestore.batch();
    for (final doc in tasksSnapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data['adminId'] == null) {
        batch2.update(doc.reference, {'adminId': adminId});
        tasksUpdated++;
      }
    }
    if (tasksUpdated > 0) {
      await batch2.commit();
    }

    debugPrint(
        'Migration complete: $usersUpdated users, $tasksUpdated tasks updated');

    return {
      'usersUpdated': usersUpdated,
      'tasksUpdated': tasksUpdated,
    };
  }

  // ========== Worker Tasks ==========

  Future<List<TaskModel>> getWorkerTasks(String workerName) async {
    final snapshot = await _tasksCollection
        .where('workerName', isEqualTo: workerName)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map((doc) => TaskModel.fromFirestore(doc)).toList();
  }

  // ========== Defect Operations ==========

  Future<String> createDefect(DefectModel defect) async {
    await _defectsCollection.doc(defect.id).set(defect.toFirestore());
    return defect.id;
  }

  Future<DefectModel?> getDefect(String defectId) async {
    final doc = await _defectsCollection.doc(defectId).get();
    if (doc.exists) {
      return DefectModel.fromFirestore(doc);
    }
    return null;
  }

  Stream<DefectModel?> defectStream(String defectId) {
    return _defectsCollection.doc(defectId).snapshots().map((doc) {
      if (doc.exists) {
        return DefectModel.fromFirestore(doc);
      }
      return null;
    });
  }

  Future<List<DefectModel>> getDefectsByWorker(String workerId) async {
    final snapshot = await _defectsCollection
        .where('reportedBy', isEqualTo: workerId)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map((doc) => DefectModel.fromFirestore(doc)).toList();
  }

  Stream<List<DefectModel>> defectsByWorkerStream(String workerId) {
    return _defectsCollection
        .where('reportedBy', isEqualTo: workerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => DefectModel.fromFirestore(doc))
            .toList());
  }

  Future<List<DefectModel>> getDefectsForAdmin(String adminId) async {
    final snapshot = await _defectsCollection
        .where('adminId', isEqualTo: adminId)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map((doc) => DefectModel.fromFirestore(doc)).toList();
  }

  Stream<List<DefectModel>> defectsForAdminStream(String adminId) {
    return _defectsCollection
        .where('adminId', isEqualTo: adminId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => DefectModel.fromFirestore(doc))
            .toList());
  }

  Future<void> updateDefectStatus(String defectId, String status,
      {String? adminResponse}) async {
    await _defectsCollection.doc(defectId).update({
      'status': status,
      'adminResponse': adminResponse,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> updateDefect(String defectId, Map<String, dynamic> data) async {
    await _defectsCollection.doc(defectId).update({
      ...data,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> deleteDefect(String defectId) async {
    await _defectsCollection.doc(defectId).delete();
  }

  Future<int> updateWorkerNameInTasks(
      String oldName, String newName, String adminName) async {
    final snapshot = await _tasksCollection
        .where('workerName', isEqualTo: oldName)
        .where('adminName', isEqualTo: adminName)
        .get();

    if (snapshot.docs.isEmpty) return 0;

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {'workerName': newName});
    }
    await batch.commit();
    debugPrint('Updated ${snapshot.docs.length} tasks with new worker name');
    return snapshot.docs.length;
  }

  Future<int> updateAdminNameInTasks(
      String oldName, String newName, String adminId) async {
    final snapshot = await _tasksCollection
        .where('adminName', isEqualTo: oldName)
        .where('adminId', isEqualTo: adminId)
        .get();

    if (snapshot.docs.isEmpty) return 0;

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {'adminName': newName});
    }
    await batch.commit();
    debugPrint('Updated ${snapshot.docs.length} tasks with new admin name');
    return snapshot.docs.length;
  }

  Future<bool> isWorkerNameTaken(String name, String adminId) async {
    final snapshot = await _tasksCollection
        .where('workerName', isEqualTo: name)
        .where('adminId', isEqualTo: adminId)
        .limit(1)
        .get();

    return snapshot.docs.isNotEmpty;
  }

  Future<bool> isAdminNameTaken(String name, String adminId) async {
    final snapshot = await _tasksCollection
        .where('adminName', isEqualTo: name)
        .where('adminId', isEqualTo: adminId)
        .limit(1)
        .get();

    return snapshot.docs.isNotEmpty;
  }

  // ========== Telegram Operations ==========

  CollectionReference get _telegramLinkCodesCollection =>
      _firestore.collection('telegram_link_codes');

  Future<Map<String, dynamic>?> verifyTelegramLinkCode(String code) async {
    final normalizedCode = code.toUpperCase().trim();
    final snapshot = await _telegramLinkCodesCollection
        .where('code', isEqualTo: normalizedCode)
        .where('used', isEqualTo: false)
        .where('expiresAt', isGreaterThan: Timestamp.now())
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      return null;
    }

    final doc = snapshot.docs.first;
    return {
      'chatId': doc['chatId'],
      'uid': doc['uid'],
      'code': doc['code'],
    };
  }

  Future<void> linkTelegramAccount(String uid, String chatId) async {
    await _usersCollection.doc(uid).update({
      'telegramChatId': chatId,
      'telegramNotifications': true,
    });
  }

  Future<void> unlinkTelegramAccount(String uid) async {
    await _usersCollection.doc(uid).update({
      'telegramChatId': null,
      'telegramNotifications': false,
    });
  }

  Future<void> updateTelegramNotifications(String uid, bool enabled) async {
    await _usersCollection.doc(uid).update({
      'telegramNotifications': enabled,
    });
  }

  Future<void> markLinkCodeAsUsed(String code) async {
    final normalizedCode = code.toUpperCase().trim();
    final snapshot = await _telegramLinkCodesCollection
        .where('code', isEqualTo: normalizedCode)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) {
      await snapshot.docs.first.reference.update({'used': true});
    }
  }

  Future<String?> getUserByTelegramChatId(String chatId) async {
    final snapshot = await _usersCollection
        .where('telegramChatId', isEqualTo: chatId)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      return null;
    }

    return snapshot.docs.first.id;
  }

  Future<String?> getTelegramChatId(String uid) async {
    final user = await getUser(uid);
    return user?.telegramChatId;
  }

  // ========== CSV Import Operations ==========

  String _generateRandomPassword() {
    final random = DateTime.now().millisecondsSinceEpoch % 9000 + 1000;
    return random.toString();
  }

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  Future<Map<String, dynamic>> importUsersFromCSV({
    required List<Map<String, dynamic>> users,
    required String adminId,
  }) async {
    int created = 0;
    int skipped = 0;
    final List<Map<String, String>> createdUsers = [];

    for (final userData in users) {
      final name = userData['name']?.toString().trim() ?? '';
      final phone = userData['phone']?.toString().trim() ?? '';
      final email = userData['email']?.toString().trim();
      final role =
          userData['role']?.toString().trim().toLowerCase() ?? 'worker';

      if (name.isEmpty || phone.isEmpty) {
        skipped++;
        continue;
      }

      final normalizedPhone = phone.replaceAll(RegExp(r'[\s\-\(\)]'), '');

      final existingSnapshot = await _usersCollection
          .where('phone', isEqualTo: normalizedPhone)
          .limit(1)
          .get();

      if (existingSnapshot.docs.isNotEmpty) {
        skipped++;
        continue;
      }

      final uid = _uuid.v4();
      final password = _generateRandomPassword();
      final pinHash = _hashPassword(password);

      final user = UserModel(
        uid: uid,
        name: name,
        phone: normalizedPhone,
        email: email,
        role: role,
        adminId: adminId,
        createdAt: DateTime.now(),
        status: 'active',
        pinHash: pinHash,
      );

      await createUser(user);

      created++;
      createdUsers.add({
        'name': name,
        'phone': normalizedPhone,
        'password': password,
      });
    }

    return {
      'created': created,
      'skipped': skipped,
      'users': createdUsers,
    };
  }
}
