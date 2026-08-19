import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/constants/firestore_paths.dart';
import '../models/expense.dart';

abstract class ExpenseRepository {
  /// [limit] bounds the initial page for the admin list; omit for callers
  /// that need the full collection (Reports screen aggregation).
  Stream<List<Expense>> streamAll({int? limit});

  Future<void> createExpense({
    required String category,
    required double amount,
    required DateTime date,
    required String description,
    required String recordedBy,
  });
}

class FirestoreExpenseRepository implements ExpenseRepository {
  FirestoreExpenseRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(FirestorePaths.expenses);

  @override
  Stream<List<Expense>> streamAll({int? limit}) {
    Query<Map<String, dynamic>> query = _collection.orderBy('date', descending: true);
    if (limit != null) query = query.limit(limit);
    return query.snapshots().map((s) => s.docs.map(Expense.fromDoc).toList());
  }

  @override
  Future<void> createExpense({
    required String category,
    required double amount,
    required DateTime date,
    required String description,
    required String recordedBy,
  }) {
    return _collection.add({
      'category': category,
      'amount': amount,
      'date': Timestamp.fromDate(date),
      'description': description,
      'recordedBy': recordedBy,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
