import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../models/salary_payment.dart';

abstract class SalaryRepository {
  /// [limit] bounds the initial page for the admin list.
  Stream<List<SalaryPayment>> streamAll({int? limit});

  /// Unlimited - MySalaryScreen computes a running "Total received" from
  /// this stream, so it must always reflect full history.
  Stream<List<SalaryPayment>> streamForRecipient(String recipientId);

  Future<void> recordPayment({
    required String recipientId,
    required String recipientName,
    required String recipientRole,
    required double amount,
    required DateTime forMonth,
    required String recordedBy,
    String? note,
  });
}

class FirestoreSalaryRepository implements SalaryRepository {
  FirestoreSalaryRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(FirestorePaths.salaryPayments);

  @override
  Stream<List<SalaryPayment>> streamAll({int? limit}) {
    Query<Map<String, dynamic>> query = _collection.orderBy('paidAt', descending: true);
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(SalaryPayment.fromDoc).toList());
  }

  @override
  Stream<List<SalaryPayment>> streamForRecipient(String recipientId) {
    return _collection
        .where('recipientId', isEqualTo: recipientId)
        .orderBy('paidAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(SalaryPayment.fromDoc).toList());
  }

  @override
  Future<void> recordPayment({
    required String recipientId,
    required String recipientName,
    required String recipientRole,
    required double amount,
    required DateTime forMonth,
    required String recordedBy,
    String? note,
  }) {
    return _collection.add({
      'recipientId': recipientId,
      'recipientName': recipientName,
      'recipientRole': recipientRole,
      'amount': amount,
      'forMonth': Timestamp.fromDate(forMonth),
      'paidAt': FieldValue.serverTimestamp(),
      'recordedBy': recordedBy,
      'note': note,
    });
  }
}
