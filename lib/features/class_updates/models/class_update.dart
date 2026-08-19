import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors `classUpdates/{id}`. Teacher-posted, batch-scoped short log of
/// what happened in a specific class session - lighter-weight than a Notice
/// (no audience concept, always tied to one batch and one class date).
class ClassUpdate {
  const ClassUpdate({
    required this.id,
    required this.batchId,
    required this.batchName,
    required this.teacherId,
    required this.teacherName,
    required this.title,
    required this.content,
    required this.classDate,
    required this.createdAt,
  });

  final String id;
  final String batchId;
  final String batchName;
  final String teacherId;
  final String teacherName;
  final String title;
  final String content;
  final DateTime classDate;
  final DateTime createdAt;

  factory ClassUpdate.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return ClassUpdate(
      id: doc.id,
      batchId: data['batchId'] as String? ?? '',
      batchName: data['batchName'] as String? ?? '',
      teacherId: data['teacherId'] as String? ?? '',
      teacherName: data['teacherName'] as String? ?? '',
      title: data['title'] as String? ?? '',
      content: data['content'] as String? ?? '',
      classDate: (data['classDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
