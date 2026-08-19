/// Centralized Firestore collection names so no screen ever hardcodes a string path.
abstract final class FirestorePaths {
  static const String users = 'users';
  static const String students = 'students';
  static const String teachers = 'teachers';
  static const String staff = 'staff';
  static const String courses = 'courses';
  static const String batches = 'batches';
  static const String attendanceRecords = 'attendanceRecords';
  static const String assignments = 'assignments';
  static const String submissions = 'submissions';
  static const String materials = 'materials';
  static const String feeInvoices = 'feeInvoices';
  static const String transactions = 'transactions';
  static const String notices = 'notices';
  static const String liveClasses = 'liveClasses';
  static const String classUpdates = 'classUpdates';
  static const String salaryPayments = 'salaryPayments';
  static const String expenses = 'expenses';
}
