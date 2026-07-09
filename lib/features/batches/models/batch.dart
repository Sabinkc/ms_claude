import 'package:cloud_firestore/cloud_firestore.dart';

class Batch {
  const Batch({
    required this.id,
    required this.courseId,
    required this.courseName,
    required this.teacherId,
    required this.teacherName,
    required this.name,
    required this.scheduleDays,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.capacity,
    required this.isActive,
  });

  final String id;
  final String courseId;
  final String courseName;
  final String teacherId;
  final String teacherName;
  final String name;
  final List<String> scheduleDays;
  final String startTime;
  final String endTime;
  final String room;
  final int capacity;
  final bool isActive;

  String get scheduleSummary =>
      '${scheduleDays.join(", ")} • $startTime - $endTime';

  factory Batch.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return Batch(
      id: doc.id,
      courseId: data['courseId'] as String? ?? '',
      courseName: data['courseName'] as String? ?? '',
      teacherId: data['teacherId'] as String? ?? '',
      teacherName: data['teacherName'] as String? ?? '',
      name: data['name'] as String? ?? '',
      scheduleDays: List<String>.from(data['scheduleDays'] as List? ?? const []),
      startTime: data['startTime'] as String? ?? '',
      endTime: data['endTime'] as String? ?? '',
      room: data['room'] as String? ?? '',
      capacity: (data['capacity'] as num?)?.toInt() ?? 0,
      isActive: data['isActive'] as bool? ?? true,
    );
  }
}
