import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../models/assignment.dart';
import '../models/submission.dart';

abstract class AssignmentRepository {
  Stream<List<Assignment>> streamForBatches(List<String> batchIds, {int? limit});
  Stream<List<Assignment>> streamForTeacher(String teacherId, {int? limit});

  Future<void> createAssignment({
    required String batchId,
    required String batchName,
    required String teacherId,
    required String teacherName,
    required String title,
    required String description,
    required DateTime dueDate,
    String? attachmentUrl,
    String? attachmentType,
  });

  Stream<List<Submission>> streamSubmissions(String assignmentId);
  Stream<Submission?> streamMySubmission(String assignmentId, String studentId);

  /// Creates the submission on first call, overwrites content on a resubmit -
  /// same doc id (studentId) satisfies both the security rules' `create`
  /// (doc doesn't exist yet) and `update` (doc exists) branches for a
  /// student's own submission.
  Future<void> submitAssignment({
    required String assignmentId,
    required String studentId,
    required String studentName,
    required String content,
    String? attachmentUrl,
    String? attachmentType,
  });

  Future<void> gradeSubmission({
    required String assignmentId,
    required String studentId,
    required String grade,
    String? feedback,
  });
}

class FirestoreAssignmentRepository implements AssignmentRepository {
  FirestoreAssignmentRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(FirestorePaths.assignments);

  CollectionReference<Map<String, dynamic>> _submissionsOf(String assignmentId) =>
      _collection.doc(assignmentId).collection(FirestorePaths.submissions);

  @override
  Stream<List<Assignment>> streamForBatches(List<String> batchIds, {int? limit}) {
    if (batchIds.isEmpty) {
      return Stream.value(const []);
    }
    // whereIn caps at 30 values - fine at this project's scale, see the
    // identical note in MaterialRepository.streamForBatches.
    Query<Map<String, dynamic>> query =
        _collection.where('batchId', whereIn: batchIds).orderBy('dueDate');
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(Assignment.fromDoc).toList());
  }

  @override
  Stream<List<Assignment>> streamForTeacher(String teacherId, {int? limit}) {
    Query<Map<String, dynamic>> query =
        _collection.where('teacherId', isEqualTo: teacherId).orderBy('dueDate');
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(Assignment.fromDoc).toList());
  }

  @override
  Future<void> createAssignment({
    required String batchId,
    required String batchName,
    required String teacherId,
    required String teacherName,
    required String title,
    required String description,
    required DateTime dueDate,
    String? attachmentUrl,
    String? attachmentType,
  }) {
    return _collection.add({
      'batchId': batchId,
      'batchName': batchName,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'title': title,
      'description': description,
      'dueDate': Timestamp.fromDate(dueDate),
      'createdAt': FieldValue.serverTimestamp(),
      'attachmentUrl': attachmentUrl,
      'attachmentType': attachmentType,
    });
  }

  @override
  Stream<List<Submission>> streamSubmissions(String assignmentId) {
    return _submissionsOf(assignmentId)
        .snapshots()
        .map((s) => s.docs.map(Submission.fromDoc).toList());
  }

  @override
  Stream<Submission?> streamMySubmission(String assignmentId, String studentId) {
    return _submissionsOf(assignmentId)
        .doc(studentId)
        .snapshots()
        .map((doc) => doc.exists ? Submission.fromDoc(doc) : null);
  }

  @override
  Future<void> submitAssignment({
    required String assignmentId,
    required String studentId,
    required String studentName,
    required String content,
    String? attachmentUrl,
    String? attachmentType,
  }) {
    // Only overwrite the attachment fields when a new file was actually
    // picked - a text-only resubmit shouldn't wipe out a prior attachment.
    return _submissionsOf(assignmentId).doc(studentId).set({
      'studentName': studentName,
      'content': content,
      'submittedAt': FieldValue.serverTimestamp(),
      'status': SubmissionStatus.submitted,
      'attachmentUrl': ?attachmentUrl,
      'attachmentType': ?attachmentType,
    }, SetOptions(merge: true));
  }

  @override
  Future<void> gradeSubmission({
    required String assignmentId,
    required String studentId,
    required String grade,
    String? feedback,
  }) {
    return _submissionsOf(assignmentId).doc(studentId).update({
      'grade': grade,
      'feedback': feedback,
      'gradedAt': FieldValue.serverTimestamp(),
      'status': SubmissionStatus.graded,
    });
  }
}
