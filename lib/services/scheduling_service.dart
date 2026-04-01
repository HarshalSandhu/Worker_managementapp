import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../features/tasks/domain/task_model.dart';

class SchedulingService {
  final FirebaseFirestore _firestore;

  SchedulingService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<int> activateScheduledTasks() async {
    final now = DateTime.now();
    int activatedCount = 0;

    try {
      // First get all scheduled tasks, then filter in code
      // (Firestore doesn't support multiple inequality queries)
      final snapshot = await _firestore
          .collection('tasks')
          .where('status', isEqualTo: 'scheduled')
          .get();

      debugPrint(
          'SchedulingService: Found ${snapshot.docs.length} scheduled tasks');

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final scheduledAt = (data['scheduledAt'] as Timestamp?)?.toDate();

        debugPrint(
            'SchedulingService: Checking task "${data['title']}" - scheduledAt: $scheduledAt, now: $now');

        if (scheduledAt != null && scheduledAt.isBefore(now) ||
            scheduledAt != null && scheduledAt.isAtSameMomentAs(now)) {
          debugPrint('SchedulingService: Activating task "${data['title']}"');

          await doc.reference.update({
            'status': 'in_progress',
            'updatedAt': Timestamp.fromDate(now),
          });

          final task = TaskModel.fromFirestore(doc);
          await _sendNotification(task);

          if (task.isRecurring && task.recurringType != null) {
            await _createNextRecurringTask(task);
          }

          activatedCount++;
          debugPrint('SchedulingService: Activated task: ${task.title}');
        } else {
          debugPrint('SchedulingService: Task not yet due: ${data['title']}');
        }
      }
    } catch (e) {
      debugPrint('Error activating scheduled tasks: $e');
    }

    return activatedCount;
  }

  Future<void> _createNextRecurringTask(TaskModel parentTask) async {
    if (parentTask.recurringEndDate != null) {
      final nextScheduledAt = _getNextScheduledDate(
        parentTask.scheduledAt ?? DateTime.now(),
        parentTask.recurringType!,
      );

      if (nextScheduledAt.isAfter(parentTask.recurringEndDate!)) {
        debugPrint('Recurring task reached end date: ${parentTask.title}');
        return;
      }

      try {
        final newTask = TaskModel(
          id: '',
          title: parentTask.title,
          description: parentTask.description,
          workerName: parentTask.workerName,
          adminName: parentTask.adminName,
          adminId: parentTask.adminId,
          status: 'scheduled',
          priority: parentTask.priority,
          priorityOrder: parentTask.priorityOrder,
          deadline:
              _getNextDeadline(parentTask.deadline, parentTask.recurringType!),
          attachments: parentTask.attachments,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          scheduledAt: nextScheduledAt,
          isRecurring: true,
          recurringType: parentTask.recurringType,
          recurringEndDate: parentTask.recurringEndDate,
          parentTaskId: parentTask.id,
        );

        await _firestore.collection('tasks').add(newTask.toFirestore());
        debugPrint('Created next recurring task for: ${parentTask.title}');
      } catch (e) {
        debugPrint('Error creating recurring task: $e');
      }
    }
  }

  DateTime _getNextScheduledDate(DateTime current, String recurringType) {
    switch (recurringType) {
      case 'daily':
        return DateTime(
          current.year,
          current.month,
          current.day + 1,
          current.hour,
          current.minute,
        );
      case 'weekly':
        return current.add(const Duration(days: 7));
      case 'monthly':
        return DateTime(
          current.year,
          current.month + 1,
          current.day,
          current.hour,
          current.minute,
        );
      default:
        return current.add(const Duration(days: 1));
    }
  }

  DateTime? _getNextDeadline(DateTime? currentDeadline, String recurringType) {
    if (currentDeadline == null) return null;

    switch (recurringType) {
      case 'daily':
        return DateTime(
          currentDeadline.year,
          currentDeadline.month,
          currentDeadline.day + 1,
          currentDeadline.hour,
          currentDeadline.minute,
        );
      case 'weekly':
        return currentDeadline.add(const Duration(days: 7));
      case 'monthly':
        return DateTime(
          currentDeadline.year,
          currentDeadline.month + 1,
          currentDeadline.day,
          currentDeadline.hour,
          currentDeadline.minute,
        );
      default:
        return currentDeadline.add(const Duration(days: 1));
    }
  }

  Future<void> _sendNotification(TaskModel task) async {
    try {
      await _firestore
          .collection('users')
          .doc(task.adminId)
          .collection('notifications')
          .add({
        'type': 'task_activated',
        'title': 'New Task Activated',
        'body': 'Task "${task.title}" is now visible to ${task.workerName}',
        'taskId': task.id,
        'workerName': task.workerName,
        'read': false,
        'createdAt': Timestamp.fromDate(DateTime.now()),
      });
      debugPrint('Notification sent for task activation: ${task.title}');
    } catch (e) {
      debugPrint('Error sending notification: $e');
    }
  }

  Future<int> getScheduledTasksCount() async {
    final snapshot = await _firestore
        .collection('tasks')
        .where('status', isEqualTo: 'scheduled')
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  Stream<int> scheduledTasksCountStream() {
    return _firestore
        .collection('tasks')
        .where('status', isEqualTo: 'scheduled')
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }
}
