import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../models/class_update.dart';

abstract class ClassUpdateRepository {
  Stream<List<ClassUpdate>> streamForBatches(List<String> batchIds, {int? limit});
  Stream<List<ClassUpdate>> streamForTeacher(String teacherId, {int? limit});

  Future<void> createClassUpdate({
    required String batchId,
    required String batchName,
    required String teacherId,
    required String teacherName,
    required String title,
    required String content,
    required DateTime classDate,
  });
}

class FirestoreClassUpdateRepository implements ClassUpdateRepository {
  FirestoreClassUpdateRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(FirestorePaths.classUpdates);

  @override
  Stream<List<ClassUpdate>> streamForBatches(List<String> batchIds, {int? limit}) {
    if (batchIds.isEmpty) {
      return Stream.value(const []);
    }
    // whereIn caps at 30 values - fine at this project's scale, same note as
    // MaterialRepository/AssignmentRepository.streamForBatches.
    Query<Map<String, dynamic>> query = _collection
        .where('batchId', whereIn: batchIds)
        .orderBy('classDate', descending: true);
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(ClassUpdate.fromDoc).toList());
  }

  @override
  Stream<List<ClassUpdate>> streamForTeacher(String teacherId, {int? limit}) {
    Query<Map<String, dynamic>> query = _collection
        .where('teacherId', isEqualTo: teacherId)
        .orderBy('classDate', descending: true);
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(ClassUpdate.fromDoc).toList());
  }

  @override
  Future<void> createClassUpdate({
    required String batchId,
    required String batchName,
    required String teacherId,
    required String teacherName,
    required String title,
    required String content,
    required DateTime classDate,
  }) {
    return _collection.add({
      'batchId': batchId,
      'batchName': batchName,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'title': title,
      'content': content,
      'classDate': Timestamp.fromDate(classDate),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
