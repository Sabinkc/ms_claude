import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../models/notice.dart';

abstract class NoticeRepository {
  /// All notices, newest first. Audience filtering (does this notice apply
  /// to *this* viewer) happens client-side via [Notice.isVisibleForBatches] -
  /// a deliberate simplification for the 3-day build's notice volume.
  Stream<List<Notice>> streamAll();

  Future<void> createNotice({
    required String title,
    required String body,
    required String audience,
    String? targetId,
    String? targetName,
    required String createdBy,
    required String createdByName,
    required String createdByRole,
  });

  Future<void> deleteNotice(String noticeId);
}

class FirestoreNoticeRepository implements NoticeRepository {
  FirestoreNoticeRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(FirestorePaths.notices);

  @override
  Stream<List<Notice>> streamAll() {
    return _collection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(Notice.fromDoc).toList());
  }

  @override
  Future<void> createNotice({
    required String title,
    required String body,
    required String audience,
    String? targetId,
    String? targetName,
    required String createdBy,
    required String createdByName,
    required String createdByRole,
  }) {
    return _collection.add({
      'title': title,
      'body': body,
      'audience': audience,
      'targetId': targetId,
      'targetName': targetName,
      'createdBy': createdBy,
      'createdByName': createdByName,
      'createdByRole': createdByRole,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteNotice(String noticeId) {
    return _collection.doc(noticeId).delete();
  }
}
