class AppConstants {
  static const String appName = 'Worker Management';
  static const String appVersion = '1.0.0';

  static const String usersCollection = 'Users';
  static const String tasksCollection = 'tasks';
  static const String commentsCollection = 'comments';
  static const String notificationsCollection = 'notifications';

  static const String storageTaskAttachments = 'tasks';
  static const String storageProfileImages = 'profiles';

  static const int otpLength = 6;
  static const int otpTimeoutSeconds = 60;

  static const int maxAttachmentSizeMb = 10;
  static const List<String> allowedFileExtensions = [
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
}

class UserRoles {
  static const String admin = 'admin';
  static const String manager = 'manager';
  static const String worker = 'worker';

  static const List<String> all = [admin, manager, worker];
}

class TaskStatus {
  static const String pending = 'pending';
  static const String inProgress = 'in_progress';
  static const String waitingForApproval = 'waiting_for_approval';
  static const String completed = 'completed';

  static const List<String> all = [
    pending,
    inProgress,
    waitingForApproval,
    completed
  ];

  static String displayName(String status) {
    switch (status) {
      case pending:
        return 'Pending';
      case inProgress:
        return 'In Progress';
      case waitingForApproval:
        return 'Waiting for Approval';
      case completed:
        return 'Completed';
      default:
        return status;
    }
  }
}

class TaskPriority {
  static const String low = 'low';
  static const String medium = 'medium';
  static const String high = 'high';

  static const List<String> all = [low, medium, high];

  static String displayName(String priority) {
    switch (priority) {
      case low:
        return 'Low';
      case medium:
        return 'Medium';
      case high:
        return 'High';
      default:
        return priority;
    }
  }
}

class UserStatus {
  static const String active = 'active';
  static const String inactive = 'inactive';

  static const List<String> all = [active, inactive];
}
