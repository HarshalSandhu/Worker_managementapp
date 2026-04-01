// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Worker Management';

  @override
  String get login => 'Login';

  @override
  String get logout => 'Logout';

  @override
  String get home => 'Home';

  @override
  String get settings => 'Settings';

  @override
  String get adminDashboard => 'Admin Dashboard';

  @override
  String get workerDashboard => 'Worker Dashboard';

  @override
  String get tasks => 'Tasks';

  @override
  String get createTask => 'Create Task';

  @override
  String get editTask => 'Edit Task';

  @override
  String get taskTitle => 'Task Title';

  @override
  String get taskDescription => 'Description';

  @override
  String get assignedTo => 'Assigned To';

  @override
  String get assignedBy => 'Assigned By';

  @override
  String get priority => 'Priority';

  @override
  String get status => 'Status';

  @override
  String get deadline => 'Deadline';

  @override
  String get dueDate => 'Due Date';

  @override
  String get dueTime => 'Due Time';

  @override
  String get pending => 'Pending';

  @override
  String get inProgress => 'In Progress';

  @override
  String get completed => 'Completed';

  @override
  String get cancelled => 'Cancelled';

  @override
  String get scheduled => 'Scheduled';

  @override
  String get high => 'High';

  @override
  String get medium => 'Medium';

  @override
  String get low => 'Low';

  @override
  String get defects => 'Defects';

  @override
  String get reportDefect => 'Report Defect';

  @override
  String get raiseTicket => 'Raise Ticket';

  @override
  String get myDefects => 'My Defects';

  @override
  String get myTickets => 'My Tickets';

  @override
  String get myTasks => 'My Tasks';

  @override
  String get messages => 'Messages';

  @override
  String get noTasksAssigned => 'No tasks assigned';

  @override
  String get defectDetails => 'Defect Details';

  @override
  String get resolved => 'Resolved';

  @override
  String get rejected => 'Rejected';

  @override
  String get reopen => 'Reopen';

  @override
  String get workers => 'Workers';

  @override
  String get addWorker => 'Add Worker';

  @override
  String get editWorker => 'Edit Worker';

  @override
  String get workerName => 'Name';

  @override
  String get workerPhone => 'Phone';

  @override
  String get workerEmail => 'Email';

  @override
  String get importUsers => 'Import Users';

  @override
  String get importFromCsv => 'Import from CSV';

  @override
  String get selectCsvFile => 'Select CSV File';

  @override
  String get preview => 'Preview';

  @override
  String get import => 'Import';

  @override
  String get created => 'Created';

  @override
  String get skipped => 'Skipped';

  @override
  String get success => 'Success';

  @override
  String get error => 'Error';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get confirm => 'Confirm';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get loading => 'Loading...';

  @override
  String get noTasks => 'No tasks found';

  @override
  String get noWorkers => 'No workers found';

  @override
  String get noDefects => 'No defects found';

  @override
  String get search => 'Search';

  @override
  String get filter => 'Filter';

  @override
  String get all => 'All';

  @override
  String get active => 'Active';

  @override
  String get completedTasks => 'Completed Tasks';

  @override
  String get pendingTasks => 'Pending Tasks';

  @override
  String get totalWorkers => 'Total Workers';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get hindi => 'Hindi';

  @override
  String get telegramSettings => 'Telegram Settings';

  @override
  String get telegramBot => 'Telegram Bot';

  @override
  String get linkTelegram => 'Link Telegram';

  @override
  String get unlinkTelegram => 'Unlink Telegram';

  @override
  String get notifications => 'Notifications';

  @override
  String get profile => 'Profile';

  @override
  String get changePassword => 'Change Password';

  @override
  String get about => 'About';

  @override
  String get version => 'Version';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get termsOfService => 'Terms of Service';

  @override
  String get contactSupport => 'Contact Support';

  @override
  String get submit => 'Submit';

  @override
  String get update => 'Update';

  @override
  String get view => 'View';

  @override
  String get close => 'Close';

  @override
  String get back => 'Back';

  @override
  String get next => 'Next';

  @override
  String get done => 'Done';

  @override
  String get uploadFile => 'Upload File';

  @override
  String get attachments => 'Attachments';

  @override
  String get image => 'Image';

  @override
  String get document => 'Document';

  @override
  String get audio => 'Audio';

  @override
  String get record => 'Record';

  @override
  String get stop => 'Stop';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get download => 'Download';

  @override
  String get deleteRecord => 'Delete Record';

  @override
  String get confirmDelete => 'Are you sure you want to delete?';

  @override
  String get taskCreated => 'Task created successfully';

  @override
  String get taskUpdated => 'Task updated successfully';

  @override
  String get taskDeleted => 'Task deleted successfully';

  @override
  String get defectReported => 'Defect reported successfully';

  @override
  String get userCreated => 'User created successfully';

  @override
  String usersImported(int count) {
    return '$count users imported successfully';
  }

  @override
  String get invalidCsv => 'Invalid CSV file';

  @override
  String get noValidUsers => 'No valid users found in CSV';

  @override
  String get phoneExists => 'Phone number already exists';

  @override
  String get requiredField => 'This field is required';

  @override
  String get invalidPhone => 'Invalid phone number';

  @override
  String get invalidEmail => 'Invalid email address';

  @override
  String passwordGenerated(String password) {
    return 'Password: $password';
  }

  @override
  String get speakNow => 'Speak now...';

  @override
  String get listening => 'Listening...';

  @override
  String get voiceRecording => 'Voice Recording';

  @override
  String get tapToRecord => 'Tap to record';

  @override
  String get tapToStop => 'Tap to stop';

  @override
  String get recordingComplete => 'Recording complete';

  @override
  String get speechNotRecognized => 'Speech not recognized';
}
