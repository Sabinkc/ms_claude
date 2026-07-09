import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../models/batch.dart';

abstract class BatchRepository {
  Stream<List<Batch>> streamBatches();
  Stream<List<Batch>> streamBatchesForTeacher(String teacherId);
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
  Stream<List<Batch>> streamBatches() {
    return _collection.orderBy('name').snapshots().map(
          (s) => s.docs.map(Batch.fromDoc).toList(),
        );
  }

  @override
  Stream<List<Batch>> streamBatchesForTeacher(String teacherId) {
    return _collection
        .where('teacherId', isEqualTo: teacherId)
        .orderBy('name')
        .snapshots()
        .map((s) => s.docs.map(Batch.fromDoc).toList());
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
    });
  }

  @override
  Future<void> setBatchActive(String batchId, bool active) {
    return _collection.doc(batchId).update({'isActive': active});
  }
}
