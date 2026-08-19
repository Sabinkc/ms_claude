import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors `assignments/{id}`. Teacher-created, batch-scoped.
class Assignment {
  const Assignment({
    required this.id,
    required this.batchId,
    required this.batchName,
    required this.teacherId,
    required this.teacherName,
    required this.title,
    required this.description,
    required this.dueDate,
    required this.createdAt,
    this.attachmentUrl,
    this.attachmentType,
  });

  final String id;
  final String batchId;
  final String batchName;
  final String teacherId;
  final String teacherName;
  final String title;
  final String description;
  final DateTime dueDate;
  final DateTime createdAt;
  final String? attachmentUrl;
  final String? attachmentType;

  bool get hasAttachment => attachmentUrl != null;

  factory Assignment.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return Assignment(
      id: doc.id,
      batchId: data['batchId'] as String? ?? '',
      batchName: data['batchName'] as String? ?? '',
      teacherId: data['teacherId'] as String? ?? '',
      teacherName: data['teacherName'] as String? ?? '',
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      dueDate: (data['dueDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      attachmentUrl: data['attachmentUrl'] as String?,
      attachmentType: data['attachmentType'] as String?,
    );
  }
}
