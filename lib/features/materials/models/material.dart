import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors `materials/{id}`. Scoped to a batch (course-level scoping from
/// the original design is supported by the schema but not exposed in the
/// upload UI yet - same simplification as notices).
class CourseMaterial {
  const CourseMaterial({
    required this.id,
    required this.batchId,
    required this.batchName,
    required this.teacherId,
    required this.title,
    required this.fileUrl,
    required this.fileType,
    required this.uploadedAt,
  });

  final String id;
  final String batchId;
  final String batchName;
  final String teacherId;
  final String title;
  final String fileUrl;
  final String fileType;
  final DateTime uploadedAt;

  factory CourseMaterial.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return CourseMaterial(
      id: doc.id,
      batchId: data['batchId'] as String? ?? '',
      batchName: data['batchName'] as String? ?? '',
      teacherId: data['teacherId'] as String? ?? '',
      title: data['title'] as String? ?? '',
      fileUrl: data['fileUrl'] as String? ?? '',
      fileType: data['fileType'] as String? ?? '',
      uploadedAt: (data['uploadedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
