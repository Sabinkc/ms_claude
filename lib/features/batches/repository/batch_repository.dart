import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../models/batch.dart';

abstract class BatchRepository {
  /// [limit] bounds the initial page for the admin batch list; omit for
  /// callers that need the full collection (dropdowns/pickers, dashboard
  /// counts).
  Stream<List<Batch>> streamBatches({int? limit});
  Stream<List<Batch>> streamBatchesForTeacher(String teacherId, {int? limit});
  Future<Batch?> getBatch(String batchId);

  Future<void> createBatch({
    required String courseId,
    required String courseName,
    required String teacherId,
    required String teacherName,
    required String name,
    required List<String> scheduleDays,
    required String startTime,
    required String endTime,
    required String room,
    required int capacity,
    required String shift,
  });

  Future<void> updateBatch(
    String batchId, {
    required String teacherId,
    required String teacherName,
    required String name,
    required List<String> scheduleDays,
    required String startTime,
    required String endTime,
    required String room,
    required int capacity,
    required String shift,
  });

  Future<void> setBatchActive(String batchId, bool active);
}

class FirestoreBatchRepository implements BatchRepository {
  FirestoreBatchRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(FirestorePaths.batches);

  @override
  Stream<List<Batch>> streamBatches({int? limit}) {
    Query<Map<String, dynamic>> query = _collection.orderBy('name');
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(Batch.fromDoc).toList());
  }

  @override
  Stream<List<Batch>> streamBatchesForTeacher(String teacherId, {int? limit}) {
    Query<Map<String, dynamic>> query =
        _collection.where('teacherId', isEqualTo: teacherId).orderBy('name');
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(Batch.fromDoc).toList());
  }

  @override
  Future<Batch?> getBatch(String batchId) async {
    final doc = await _collection.doc(batchId).get();
    return doc.exists ? Batch.fromDoc(doc) : null;
  }

  @override
  Future<void> createBatch({
    required String courseId,
    required String courseName,
    required String teacherId,
    required String teacherName,
    required String name,
    required List<String> scheduleDays,
    required String startTime,
    required String endTime,
    required String room,
    required int capacity,
    required String shift,
  }) {
    return _collection.add({
      'courseId': courseId,
      'courseName': courseName,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'name': name,
      'scheduleDays': scheduleDays,
      'startTime': startTime,
      'endTime': endTime,
      'room': room,
      'capacity': capacity,
      'shift': shift,
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> updateBatch(
    String batchId, {
    required String teacherId,
    required String teacherName,
    required String name,
    required List<String> scheduleDays,
    required String startTime,
    required String endTime,
    required String room,
    required int capacity,
    required String shift,
  }) {
    return _collection.doc(batchId).update({
      'teacherId': teacherId,
      'teacherName': teacherName,
      'name': name,
      'scheduleDays': scheduleDays,
      'startTime': startTime,
      'endTime': endTime,
      'room': room,
      'capacity': capacity,
      'shift': shift,
    });
  }

  @override
  Future<void> setBatchActive(String batchId, bool active) {
    return _collection.doc(batchId).update({'isActive': active});
  }
}
