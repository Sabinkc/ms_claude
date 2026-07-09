import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../models/attendance_record.dart';

abstract class AttendanceRepository {
  Stream<List<AttendanceRecord>> streamForStudent(String studentId);
  Stream<List<AttendanceRecord>> streamForBatch(String batchId);

  /// One doc per student for [date], keyed deterministically so re-marking
  /// the same day updates rather than duplicates.
  Future<Map<String, AttendanceRecord>> getSession(String batchId, DateTime date);

  Future<void> markSession({
    required String batchId,
    required String courseId,
    required DateTime date,
    required String markedBy,
    required Map<String, String> studentIdToName,
    required Map<String, String> studentIdToStatus,
  });
}

class FirestoreAttendanceRepository implements AttendanceRepository {
  FirestoreAttendanceRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(FirestorePaths.attendanceRecords);

  String _dayKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String _docId(String batchId, DateTime date, String studentId) =>
      '${batchId}_${_dayKey(date)}_$studentId';

  @override
  Stream<List<AttendanceRecord>> streamForStudent(String studentId) {
    return _collection
        .where('studentId', isEqualTo: studentId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((s) => s.docs.map(AttendanceRecord.fromDoc).toList());
  }

  @override
  Stream<List<AttendanceRecord>> streamForBatch(String batchId) {
    return _collection
        .where('batchId', isEqualTo: batchId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((s) => s.docs.map(AttendanceRecord.fromDoc).toList());
  }

  @override
  Future<Map<String, AttendanceRecord>> getSession(String batchId, DateTime date) async {
    final dayStart = DateTime(date.year, date.month, date.day);
    final dayEnd = dayStart.add(const Duration(days: 1));
    final snapshot = await _collection
        .where('batchId', isEqualTo: batchId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart))
        .where('date', isLessThan: Timestamp.fromDate(dayEnd))
        .get();
    final records = snapshot.docs.map(AttendanceRecord.fromDoc);
    return {for (final r in records) r.studentId: r};
  }

  @override
  Future<void> markSession({
    required String batchId,
    required String courseId,
    required DateTime date,
    required String markedBy,
    required Map<String, String> studentIdToName,
    required Map<String, String> studentIdToStatus,
  }) async {
    final dayStart = DateTime(date.year, date.month, date.day);
    final batch = _firestore.batch();
    for (final entry in studentIdToStatus.entries) {
      final studentId = entry.key;
      final status = entry.value;
      final docRef = _collection.doc(_docId(batchId, dayStart, studentId));
      batch.set(docRef, {
        'batchId': batchId,
        'courseId': courseId,
        'studentId': studentId,
        'studentName': studentIdToName[studentId] ?? '',
        'date': Timestamp.fromDate(dayStart),
        'status': status,
        'markedBy': markedBy,
        'markedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}
