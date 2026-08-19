import 'package:cloud_firestore/cloud_firestore.dart';

abstract final class SubmissionStatus {
  static const String submitted = 'submitted';
  static const String graded = 'graded';
}

/// Mirrors `assignments/{assignmentId}/submissions/{studentUid}` - doc id is
/// always the student's uid, one submission per student per assignment.
class Submission {
  const Submission({
    required this.studentId,
    required this.studentName,
    required this.content,
    required this.submittedAt,
    required this.status,
    this.grade,
    this.feedback,
    this.gradedAt,
    this.attachmentUrl,
    this.attachmentType,
  });

  final String studentId;
  final String studentName;
  final String content;
  final DateTime submittedAt;
  final String status;
  final String? grade;
  final String? feedback;
  final DateTime? gradedAt;
  final String? attachmentUrl;
  final String? attachmentType;

  bool get hasAttachment => attachmentUrl != null;

  factory Submission.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return Submission(
      studentId: doc.id,
      studentName: data['studentName'] as String? ?? '',
      content: data['content'] as String? ?? '',
      submittedAt: (data['submittedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: data['status'] as String? ?? SubmissionStatus.submitted,
      grade: data['grade'] as String?,
      feedback: data['feedback'] as String?,
      gradedAt: (data['gradedAt'] as Timestamp?)?.toDate(),
      attachmentUrl: data['attachmentUrl'] as String?,
      attachmentType: data['attachmentType'] as String?,
    );
  }
}
