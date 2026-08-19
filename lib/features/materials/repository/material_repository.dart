import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../models/material.dart';

abstract class MaterialRepository {
  Stream<List<CourseMaterial>> streamForBatch(String batchId, {int? limit});
  Stream<List<CourseMaterial>> streamForBatches(List<String> batchIds, {int? limit});

  Future<void> createMaterial({
    required String batchId,
    required String batchName,
    required String teacherId,
    required String title,
    required String fileUrl,
    required String fileType,
  });

  Future<void> deleteMaterial(String materialId);
}

class FirestoreMaterialRepository implements MaterialRepository {
  FirestoreMaterialRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(FirestorePaths.materials);

  @override
  Stream<List<CourseMaterial>> streamForBatch(String batchId, {int? limit}) {
    Query<Map<String, dynamic>> query = _collection
        .where('batchId', isEqualTo: batchId)
        .orderBy('uploadedAt', descending: true);
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(CourseMaterial.fromDoc).toList());
  }

  @override
  Stream<List<CourseMaterial>> streamForBatches(List<String> batchIds, {int? limit}) {
    if (batchIds.isEmpty) {
      return Stream.value(const []);
    }
    // whereIn caps at 30 values - fine at this project's scale (a student
    // is realistically in a handful of batches, not dozens).
    Query<Map<String, dynamic>> query = _collection
        .where('batchId', whereIn: batchIds)
        .orderBy('uploadedAt', descending: true);
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(CourseMaterial.fromDoc).toList());
  }

  @override
  Future<void> createMaterial({
    required String batchId,
    required String batchName,
    required String teacherId,
    required String title,
    required String fileUrl,
    required String fileType,
  }) {
    return _collection.add({
      'batchId': batchId,
      'batchName': batchName,
      'teacherId': teacherId,
      'title': title,
      'fileUrl': fileUrl,
      'fileType': fileType,
      'uploadedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteMaterial(String materialId) {
    return _collection.doc(materialId).delete();
  }
}
