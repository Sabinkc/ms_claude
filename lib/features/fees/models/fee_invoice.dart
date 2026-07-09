import 'package:cloud_firestore/cloud_firestore.dart';

/// Simplified to due/paid only for v1 - no partial/overdue automation, see
/// project memory "three-day-mvp-scope".
abstract final class InvoiceStatus {
  static const String due = 'due';
  static const String paid = 'paid';
}

/// Mirrors `feeInvoices/{id}`.
class FeeInvoice {
  const FeeInvoice({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.amount,
    required this.description,
    required this.dueDate,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String studentId;
  final String studentName;
  final double amount;
  final String description;
  final DateTime dueDate;
  final String status;
  final DateTime createdAt;

  bool get isPaid => status == InvoiceStatus.paid;
  bool get isOverdue => !isPaid && dueDate.isBefore(DateTime.now());

  factory FeeInvoice.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return FeeInvoice(
      id: doc.id,
      studentId: data['studentId'] as String? ?? '',
      studentName: data['studentName'] as String? ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      description: data['description'] as String? ?? '',
      dueDate: (data['dueDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: data['status'] as String? ?? InvoiceStatus.due,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
