import 'package:cloud_firestore/cloud_firestore.dart';

/// Mirrors `feeInvoices/{invoiceId}/transactions/{id}`. Always recorded for
/// the full invoice amount since v1 has no partial payments - it exists as a
/// payment-history record, not a running balance.
class FeeTransaction {
  const FeeTransaction({
    required this.id,
    required this.amount,
    required this.paidAt,
    required this.recordedBy,
    this.method,
    this.note,
  });

  final String id;
  final double amount;
  final DateTime paidAt;
  final String recordedBy;
  final String? method;
  final String? note;

  factory FeeTransaction.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return FeeTransaction(
      id: doc.id,
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      paidAt: (data['paidAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      recordedBy: data['recordedBy'] as String? ?? '',
      method: data['method'] as String?,
      note: data['note'] as String?,
    );
  }
}
