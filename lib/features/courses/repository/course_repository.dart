import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../models/course.dart';

abstract class CourseRepository {
  /// [limit] bounds the initial page for the admin course list; omit for
  /// callers that need the full collection (batch-form dropdown).
  Stream<List<Course>> streamCourses({int? limit});
  Future<Course?> getCourse(String courseId);
  Future<bool> courseNameExists(String name, {String? excludingId});

  Future<void> createCourse({
    required String name,
    required String description,
    required int durationWeeks,
    required double feeAmount,
    required String feeType,
  });

  Future<void> updateCourse(
    String courseId, {
    required String name,
    required String description,
    required int durationWeeks,
    required double feeAmount,
    required String feeType,
  });

  Future<void> setCourseActive(String courseId, bool active);
}

class FirestoreCourseRepository implements CourseRepository {
  FirestoreCourseRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(FirestorePaths.courses);

  @override
  Stream<List<Course>> streamCourses({int? limit}) {
    Query<Map<String, dynamic>> query = _collection.orderBy('name');
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(Course.fromDoc).toList());
  }

  @override
  Future<Course?> getCourse(String courseId) async {
    final doc = await _collection.doc(courseId).get();
    return doc.exists ? Course.fromDoc(doc) : null;
  }

  @override
  Future<bool> courseNameExists(String name, {String? excludingId}) async {
    final result =
        await _collection.where('name', isEqualTo: name).limit(2).get();
    return result.docs.any((doc) => doc.id != excludingId);
  }

  @override
  Future<void> createCourse({
    required String name,
    required String description,
    required int durationWeeks,
    required double feeAmount,
    required String feeType,
  }) {
    return _collection.add({
      'name': name,
      'description': description,
      'durationWeeks': durationWeeks,
      'feeAmount': feeAmount,
      'feeType': feeType,
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateCourse(
    String courseId, {
    required String name,
    required String description,
    required int durationWeeks,
    required double feeAmount,
    required String feeType,
  }) {
    return _collection.doc(courseId).update({
      'name': name,
      'description': description,
      'durationWeeks': durationWeeks,
      'feeAmount': feeAmount,
      'feeType': feeType,
    });
  }

  @override
  Future<void> setCourseActive(String courseId, bool active) {
    return _collection.doc(courseId).update({'isActive': active});
  }
}
