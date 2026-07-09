import 'package:cloud_firestore/cloud_firestore.dart';

abstract final class AttendanceStatus {
  static const String present = 'present';
  static const String absent = 'absent';
  static const String late = 'late';

  static const List<String> all = [present, absent, late];

  static String label(String value) {
    switch (value) {
      case absent:
        return 'Absent';
      case late:
        return 'Late';
      case present:
      default:
        return 'Present';
    }
  }
}

/// Mirrors `attendanceRecords/{id}` - one doc per student per session.
/// Top-level (not nested under batches) so it's queryable by studentId
/// directly for the student's own attendance history.
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.batchId,
    required this.courseId,
    required this.studentId,
    required this.studentName,
    required this.date,
    required this.status,
    required this.markedBy,
  });

  final String id;
  final String batchId;
  final String courseId;
  final String studentId;
  final String studentName;
  final DateTime date;
  final String status;
  final String markedBy;

  factory AttendanceRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return AttendanceRecord(
      id: doc.id,
      batchId: data['batchId'] as String? ?? '',
      courseId: data['courseId'] as String? ?? '',
      studentId: data['studentId'] as String? ?? '',
      studentName: data['studentName'] as String? ?? '',
      date: (data['date'] as Timestamp).toDate(),
      status: data['status'] as String? ?? AttendanceStatus.present,
      markedBy: data['markedBy'] as String? ?? '',
    );
  }
}
