import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import '../features/tasks/domain/task_model.dart';
import '../features/defects/domain/defect_model.dart';

class StorageResult {
  final bool success;
  final List<TaskAttachment> attachments;
  final String? errorMessage;

  StorageResult({
    required this.success,
    this.attachments = const [],
    this.errorMessage,
  });
}

class StorageService {
  static const bool _storageEnabled = true;
  static const int maxFileSizeMB = 10;
  static const List<String> allowedExtensions = [
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
    'pdf',
    'doc',
    'docx',
    'xls',
    'xlsx',
    'ppt',
    'pptx',
    'txt',
    'zip',
    'rar',
    '7z',
  ];

  bool get isStorageEnabled => _storageEnabled;

  String _getFileType(String fileName) {
    final ext = path.extension(fileName).toLowerCase().replaceAll('.', '');
    switch (ext) {
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'webp':
        return 'image';
      case 'pdf':
        return 'pdf';
      case 'doc':
      case 'docx':
        return 'document';
      case 'xls':
      case 'xlsx':
        return 'spreadsheet';
      case 'ppt':
      case 'pptx':
        return 'presentation';
      case 'txt':
        return 'text';
      case 'zip':
      case 'rar':
      case '7z':
        return 'archive';
      default:
        return 'other';
    }
  }

  String _getMimeType(String extension) {
    switch (extension.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      case 'pdf':
        return 'application/pdf';
      case 'doc':
        return 'application/msword';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'xls':
        return 'application/vnd.ms-excel';
      case 'xlsx':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'ppt':
        return 'application/vnd.ms-powerpoint';
      case 'pptx':
        return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
      case 'txt':
        return 'text/plain';
      case 'zip':
        return 'application/zip';
      case 'rar':
        return 'application/vnd.rar';
      case '7z':
        return 'application/x-7z-compressed';
      default:
        return 'application/octet-stream';
    }
  }

  Future<StorageResult> uploadTaskAttachments(
    String taskId,
    List<PlatformFile> files,
  ) async {
    if (!_storageEnabled) {
      return StorageResult(
        success: false,
        errorMessage: 'Storage is disabled',
      );
    }

    if (files.isEmpty) {
      return StorageResult(success: true, attachments: []);
    }

    final List<TaskAttachment> attachments = [];
    final List<String> failedFiles = [];

    for (final file in files) {
      debugPrint('StorageService: Processing file: ${file.name}');

      try {
        if (file.size > maxFileSizeMB * 1024 * 1024) {
          failedFiles.add('${file.name} (exceeds ${maxFileSizeMB}MB limit)');
          continue;
        }

        final ext = path.extension(file.name).toLowerCase().replaceAll('.', '');
        if (!allowedExtensions.contains(ext)) {
          failedFiles.add('${file.name} (unsupported file type)');
          continue;
        }

        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final sanitizedName = file.name.replaceAll(RegExp(r'[^\w\s.-]'), '_');
        final uniqueName = '${timestamp}_$sanitizedName';
        final storagePath = 'tasks/$taskId/$uniqueName';

        debugPrint('StorageService: Uploading to $storagePath');

        Uint8List? fileBytes;

        if (kIsWeb) {
          fileBytes = file.bytes;
          debugPrint(
              'StorageService: Web mode - using file.bytes, length: ${fileBytes?.length}');
        } else {
          if (file.bytes != null) {
            fileBytes = file.bytes;
          } else if (file.path != null) {
            fileBytes = await File(file.path!).readAsBytes();
          }
        }

        if (fileBytes == null || fileBytes.isEmpty) {
          debugPrint('StorageService: fileBytes is null or empty');
          failedFiles.add('${file.name} (unable to read file)');
          continue;
        }

        final ref = FirebaseStorage.instance.ref().child(storagePath);
        final metadata = SettableMetadata(contentType: _getMimeType(ext));

        UploadTask uploadTask = ref.putData(fileBytes, metadata);
        final TaskSnapshot snapshot = await uploadTask;
        final String url = await snapshot.ref.getDownloadURL();

        debugPrint('StorageService: Uploaded ${file.name} -> $url');

        attachments.add(TaskAttachment(
          url: url,
          name: file.name,
          type: _getFileType(file.name),
          size: file.size,
        ));
      } catch (e, stackTrace) {
        debugPrint('StorageService: Error uploading ${file.name}: $e');
        debugPrint('StorageService: Stack trace: $stackTrace');
        failedFiles.add('${file.name} (upload failed)');
      }
    }

    String? errorMessage;
    if (failedFiles.isNotEmpty && attachments.isEmpty) {
      errorMessage = 'Failed to upload: ${failedFiles.join(", ")}';
    } else if (failedFiles.isNotEmpty) {
      errorMessage = 'Some files failed: ${failedFiles.join(", ")}';
    }

    return StorageResult(
      success: attachments.isNotEmpty,
      attachments: attachments,
      errorMessage: errorMessage,
    );
  }

  Future<String?> uploadProfileImage(String userId, PlatformFile file) async {
    if (!_storageEnabled) {
      return null;
    }

    try {
      final ext = path.extension(file.name).toLowerCase().replaceAll('.', '');
      if (!['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext)) {
        return null;
      }

      if (file.size > 5 * 1024 * 1024) {
        return null;
      }

      final storagePath =
          'profiles/$userId/profile_${DateTime.now().millisecondsSinceEpoch}.$ext';
      final ref = FirebaseStorage.instance.ref().child(storagePath);

      Uint8List? fileBytes;

      if (kIsWeb) {
        fileBytes = file.bytes;
      } else {
        if (file.bytes != null) {
          fileBytes = file.bytes;
        } else if (file.path != null) {
          fileBytes = await File(file.path!).readAsBytes();
        }
      }

      if (fileBytes == null) {
        return null;
      }

      final metadata = SettableMetadata(contentType: _getMimeType(ext));
      final uploadTask = ref.putData(fileBytes, metadata);
      final snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      debugPrint('Error uploading profile image: $e');
      return null;
    }
  }

  Future<List<DefectImage>> uploadDefectImages(
    String defectId,
    List<PlatformFile> files,
  ) async {
    if (!_storageEnabled) {
      debugPrint('StorageService: Storage is disabled');
      return [];
    }

    if (files.isEmpty) {
      return [];
    }

    final List<DefectImage> images = [];

    for (final file in files) {
      try {
        if (file.size > maxFileSizeMB * 1024 * 1024) {
          debugPrint('Image ${file.name} exceeds max size');
          continue;
        }

        final ext = path.extension(file.name).toLowerCase().replaceAll('.', '');
        if (!['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext)) {
          debugPrint('Invalid image format: $ext');
          continue;
        }

        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final sanitizedName = file.name.replaceAll(RegExp(r'[^\w\s.-]'), '_');
        final uniqueName = '${timestamp}_$sanitizedName';
        final storagePath = 'defects/$defectId/$uniqueName';

        final ref = FirebaseStorage.instance.ref().child(storagePath);

        Uint8List? fileBytes;

        if (kIsWeb) {
          fileBytes = file.bytes;
        } else {
          if (file.bytes != null) {
            fileBytes = file.bytes;
          } else if (file.path != null) {
            fileBytes = await File(file.path!).readAsBytes();
          }
        }

        if (fileBytes == null || fileBytes.isEmpty) {
          debugPrint(
              'StorageService: fileBytes is null or empty for ${file.name}');
          continue;
        }

        final metadata = SettableMetadata(contentType: 'image/$ext');
        final uploadTask = ref.putData(fileBytes, metadata);
        final snapshot = await uploadTask;
        final url = await snapshot.ref.getDownloadURL();

        images.add(DefectImage(
          url: url,
          name: file.name,
          size: file.size,
        ));

        debugPrint(
            'StorageService: Uploaded defect image ${file.name} -> $url');
      } catch (e) {
        debugPrint('StorageService: Error uploading image ${file.name}: $e');
      }
    }

    return images;
  }

  Future<void> deleteTaskAttachment(String taskId, String fileUrl) async {
    if (!_storageEnabled) return;
    try {
      final ref = FirebaseStorage.instance.refFromURL(fileUrl);
      await ref.delete();
    } catch (e) {
      debugPrint('Error deleting attachment: $e');
    }
  }

  Future<void> deleteAllTaskAttachments(String taskId) async {
    if (!_storageEnabled) return;
    try {
      final ref = FirebaseStorage.instance.ref().child('tasks/$taskId');
      final listResult = await ref.listAll();
      for (final file in listResult.items) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Error deleting task attachments: $e');
    }
  }

  Future<void> deleteProfileImage(String userId) async {
    if (!_storageEnabled) return;
    try {
      final ref = FirebaseStorage.instance.ref().child('profiles/$userId');
      final listResult = await ref.listAll();
      for (final file in listResult.items) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Error deleting profile images: $e');
    }
  }
}
