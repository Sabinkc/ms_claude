import 'package:cloud_firestore/cloud_firestore.dart';

abstract final class ExpenseCategory {
  static const String rent = 'rent';
  static const String utilities = 'utilities';
  static const String supplies = 'supplies';
  static const String maintenance = 'maintenance';
  static const String marketing = 'marketing';
  static const String other = 'other';

  static const List<String> all = [rent, utilities, supplies, maintenance, marketing, other];

  static String label(String category) {
    switch (category) {
      case rent:
        return 'Rent';
      case utilities:
        return 'Utilities';
      case supplies:
        return 'Supplies';
      case maintenance:
        return 'Maintenance';
      case marketing:
        return 'Marketing';
      case other:
      default:
        return 'Other';
    }
  }
}

/// Mirrors `expenses/{id}`. Admin-only, single flat log - no
/// approval/budget workflow, matching the "record what happened" pattern
/// used by fee/salary payments.
class Expense {
  const Expense({
    required this.id,
    required this.category,
    required this.amount,
    required this.date,
    required this.description,
    required this.recordedBy,
    required this.createdAt,
  });

  final String id;
  final String category;
  final double amount;
  final DateTime date;
  final String description;
  final String recordedBy;
  final DateTime createdAt;

  factory Expense.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return Expense(
      id: doc.id,
      category: data['category'] as String? ?? ExpenseCategory.other,
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      description: data['description'] as String? ?? '',
      recordedBy: data['recordedBy'] as String? ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
