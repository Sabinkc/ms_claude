import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors `salaryPayments/{id}`. One doc per payment made to a teacher or
/// staff member - no monthly-accrual/payroll-run concept, just a payment
/// log, matching the same "record what happened" simplicity as
/// FeeRepository.recordPayment.
class SalaryPayment {
  const SalaryPayment({
    required this.id,
    required this.recipientId,
    required this.recipientName,
    required this.recipientRole,
    required this.amount,
    required this.forMonth,
    required this.paidAt,
    required this.recordedBy,
    this.note,
  });

  final String id;
  final String recipientId;
  final String recipientName;
  final String recipientRole;
  final double amount;
  final DateTime forMonth;
  final DateTime paidAt;
  final String recordedBy;
  final String? note;

  factory SalaryPayment.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return SalaryPayment(
      id: doc.id,
      recipientId: data['recipientId'] as String? ?? '',
      recipientName: data['recipientName'] as String? ?? '',
      recipientRole: data['recipientRole'] as String? ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      forMonth: (data['forMonth'] as Timestamp?)?.toDate() ?? DateTime.now(),
      paidAt: (data['paidAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      recordedBy: data['recordedBy'] as String? ?? '',
      note: data['note'] as String?,
    );
  }
}
