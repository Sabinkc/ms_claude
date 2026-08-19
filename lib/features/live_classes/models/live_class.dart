import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors `liveClasses/{id}`. Teacher-scheduled, batch-scoped - same shape
/// as Assignment/Notice. [meetingUrl] is opened externally (browser/app)
/// rather than embedding any video SDK, matching how materials/notices
/// already just link out to Cloudinary-hosted files.
class LiveClass {
  const LiveClass({
    required this.id,
    required this.batchId,
    required this.batchName,
    required this.teacherId,
    required this.teacherName,
    required this.title,
    required this.meetingUrl,
    required this.scheduledAt,
    required this.createdAt,
  });

  final String id;
  final String batchId;
  final String batchName;
  final String teacherId;
  final String teacherName;
  final String title;
  final String meetingUrl;
  final DateTime scheduledAt;
  final DateTime createdAt;

  bool get isPast => scheduledAt.isBefore(DateTime.now());

  factory LiveClass.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return LiveClass(
      id: doc.id,
      batchId: data['batchId'] as String? ?? '',
      batchName: data['batchName'] as String? ?? '',
      teacherId: data['teacherId'] as String? ?? '',
      teacherName: data['teacherName'] as String? ?? '',
      title: data['title'] as String? ?? '',
      meetingUrl: data['meetingUrl'] as String? ?? '',
      scheduledAt: (data['scheduledAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
