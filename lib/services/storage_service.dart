import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import '../features/tasks/domain/task_model.dart';

class StorageService {
  // Storage is disabled to avoid costs
  // Set this to true and uncomment Firebase Storage code when you enable it
  static const bool _storageEnabled = false;

  bool get isStorageEnabled => _storageEnabled;

  Future<List<TaskAttachment>> uploadTaskAttachments(
    String taskId,
    List<PlatformFile> files,
  ) async {
    if (!_storageEnabled) {
      debugPrint('Storage is disabled. File uploads are not available.');
      return [];
    }
    return [];
  }

  Future<String?> uploadProfileImage(String userId, PlatformFile file) async {
    if (!_storageEnabled) {
      debugPrint('Storage is disabled. Profile image upload not available.');
      return null;
    }
    return null;
  }

  Future<void> deleteTaskAttachment(String taskId, String fileName) async {
    if (!_storageEnabled) return;
  }

  Future<void> deleteAllTaskAttachments(String taskId) async {
    if (!_storageEnabled) return;
  }

  Future<void> deleteProfileImage(String userId) async {
    if (!_storageEnabled) return;
  }
}
