import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../models/live_class.dart';

abstract class LiveClassRepository {
  Stream<List<LiveClass>> streamForBatches(List<String> batchIds, {int? limit});
  Stream<List<LiveClass>> streamForTeacher(String teacherId, {int? limit});

  Future<void> createLiveClass({
    required String batchId,
    required String batchName,
    required String teacherId,
    required String teacherName,
    required String title,
    required String meetingUrl,
    required DateTime scheduledAt,
  });
}

class FirestoreLiveClassRepository implements LiveClassRepository {
  FirestoreLiveClassRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(FirestorePaths.liveClasses);

  @override
  Stream<List<LiveClass>> streamForBatches(List<String> batchIds, {int? limit}) {
    if (batchIds.isEmpty) {
      return Stream.value(const []);
    }
    // whereIn caps at 30 values - fine at this project's scale, same note as
    // MaterialRepository/AssignmentRepository.streamForBatches.
    // Descending so a bounded page lands on the most recent/upcoming
    // classes rather than the oldest ones in history.
    Query<Map<String, dynamic>> query = _collection
        .where('batchId', whereIn: batchIds)
        .orderBy('scheduledAt', descending: true);
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(LiveClass.fromDoc).toList());
  }

  @override
  Stream<List<LiveClass>> streamForTeacher(String teacherId, {int? limit}) {
    Query<Map<String, dynamic>> query = _collection
        .where('teacherId', isEqualTo: teacherId)
        .orderBy('scheduledAt', descending: true);
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(LiveClass.fromDoc).toList());
  }

  @override
  Future<void> createLiveClass({
    required String batchId,
    required String batchName,
    required String teacherId,
    required String teacherName,
    required String title,
    required String meetingUrl,
    required DateTime scheduledAt,
  }) {
    return _collection.add({
      'batchId': batchId,
      'batchName': batchName,
      'teacherId': teacherId,
      'teacherName': teacherName,
      'title': title,
      'meetingUrl': meetingUrl,
      'scheduledAt': Timestamp.fromDate(scheduledAt),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
