import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../models/fee_invoice.dart';
import '../models/fee_transaction.dart';

abstract class FeeRepository {
  /// [limit] bounds the initial page for the admin invoice list; omit for
  /// callers that need the full collection (dashboard Fees Due total).
  Stream<List<FeeInvoice>> streamAll({int? limit});
  Stream<List<FeeInvoice>> streamForStudent(String studentId);

  Future<void> createInvoice({
    required String studentId,
    required String studentName,
    required double amount,
    required String description,
    required DateTime dueDate,
  });

  Stream<List<FeeTransaction>> streamTransactions(String invoiceId);

  /// All payment transactions across every invoice (collection-group query),
  /// for admin income reporting. No orderBy so it doesn't need a
  /// collection-group composite index - sorting/aggregation happens
  /// client-side in the reports screen, same pattern as the rest of this
  /// app's client-computed dashboards.
  Stream<List<FeeTransaction>> streamAllTransactions();

  /// Records a transaction for the full invoice amount and flips the
  /// invoice's status to paid, atomically - v1 has no partial payments, so
  /// "record payment" always means "mark this invoice paid".
  Future<void> recordPayment({
    required String invoiceId,
    required double amount,
    required String recordedBy,
    String? method,
    String? note,
  });
}

class FirestoreFeeRepository implements FeeRepository {
  FirestoreFeeRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(FirestorePaths.feeInvoices);

  CollectionReference<Map<String, dynamic>> _transactionsOf(String invoiceId) =>
      _collection.doc(invoiceId).collection(FirestorePaths.transactions);

  @override
  Stream<List<FeeInvoice>> streamAll({int? limit}) {
    Query<Map<String, dynamic>> query = _collection.orderBy('dueDate');
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(FeeInvoice.fromDoc).toList());
  }

  @override
  Stream<List<FeeInvoice>> streamForStudent(String studentId) {
    return _collection
        .where('studentId', isEqualTo: studentId)
        .orderBy('dueDate')
        .snapshots()
        .map((s) => s.docs.map(FeeInvoice.fromDoc).toList());
  }

  @override
  Future<void> createInvoice({
    required String studentId,
    required String studentName,
    required double amount,
    required String description,
    required DateTime dueDate,
  }) {
    return _collection.add({
      'studentId': studentId,
      'studentName': studentName,
      'amount': amount,
      'description': description,
      'dueDate': Timestamp.fromDate(dueDate),
      'status': InvoiceStatus.due,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Stream<List<FeeTransaction>> streamTransactions(String invoiceId) {
    return _transactionsOf(invoiceId)
        .orderBy('paidAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map(FeeTransaction.fromDoc).toList());
  }

  @override
  Stream<List<FeeTransaction>> streamAllTransactions() {
    return _firestore
        .collectionGroup(FirestorePaths.transactions)
        .snapshots()
        .map((s) => s.docs.map(FeeTransaction.fromDoc).toList());
  }

  @override
  Future<void> recordPayment({
    required String invoiceId,
    required double amount,
    required String recordedBy,
    String? method,
    String? note,
  }) async {
    final batch = _firestore.batch();
    final txnRef = _transactionsOf(invoiceId).doc();
    batch.set(txnRef, {
      'amount': amount,
      'paidAt': FieldValue.serverTimestamp(),
      'recordedBy': recordedBy,
      'method': method,
      'note': note,
    });
    batch.update(_collection.doc(invoiceId), {'status': InvoiceStatus.paid});
    await batch.commit();
  }
}
