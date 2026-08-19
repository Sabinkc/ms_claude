import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_chip.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/fee_invoice.dart';
import '../models/fee_transaction.dart';
import '../repository/fee_repository.dart';

/// Shared by admin and student. [canRecordPayment] (admin only) shows the
/// "Record payment" action; the invoice itself isn't re-streamed here, so
/// after recording a payment this screen pops back to the caller's live
/// list rather than trying to reflect the new status in place.
class InvoiceDetailScreen extends StatelessWidget {
  const InvoiceDetailScreen({
    super.key,
    required this.invoice,
    this.canRecordPayment = false,
  });

  final FeeInvoice invoice;
  final bool canRecordPayment;

  Future<void> _confirmPayment(BuildContext context) async {
    final adminId = context.read<AuthProvider>().appUser!.uid;
    final methodController = TextEditingController();
    final noteController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Record payment'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Mark ₹${invoice.amount.toStringAsFixed(0)} from ${invoice.studentName} as paid?'),
            const SizedBox(height: 16),
            TextField(
              controller: methodController,
              decoration: const InputDecoration(labelText: 'Method (optional, e.g. cash)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: noteController,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await sl<FeeRepository>().recordPayment(
      invoiceId: invoice.id,
      amount: invoice.amount,
      recordedBy: adminId,
      method: methodController.text.trim().isEmpty ? null : methodController.text.trim(),
      note: noteController.text.trim().isEmpty ? null : noteController.text.trim(),
    );
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(invoice.description.isEmpty ? 'Invoice' : invoice.description)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            margin: const EdgeInsets.all(16),
            color: invoice.isPaid
                ? Theme.of(context).colorScheme.primaryContainer
                : invoice.isOverdue
                    ? Theme.of(context).colorScheme.errorContainer
                    : null,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(invoice.studentName, style: Theme.of(context).textTheme.titleMedium),
                      ),
                      StatusChip(
                        label: invoice.isPaid ? 'Paid' : (invoice.isOverdue ? 'Overdue' : 'Due'),
                        tone: invoice.isPaid
                            ? StatusTone.positive
                            : (invoice.isOverdue ? StatusTone.negative : StatusTone.warning),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '₹${invoice.amount.toStringAsFixed(0)}',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    invoice.isPaid ? 'Paid' : 'Due ${DateFormat('MMM d, yyyy').format(invoice.dueDate)}',
                  ),
                ],
              ),
            ),
          ),
          if (canRecordPayment && !invoice.isPaid)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: PrimaryButton(
                label: 'Record payment',
                onPressed: () => _confirmPayment(context),
              ),
            ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
            child: SectionHeader(label: 'Payment history'),
          ),
          Expanded(
            child: StreamBuilder<List<FeeTransaction>>(
              stream: sl<FeeRepository>().streamTransactions(invoice.id),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(message: 'Could not load payment history: ${snapshot.error}');
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final transactions = snapshot.data!;
                if (transactions.isEmpty) {
                  return const EmptyState(message: 'No payments recorded yet.');
                }
                return ListView.separated(
                  itemCount: transactions.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final txn = transactions[index];
                    return ListTile(
                      title: Text('₹${txn.amount.toStringAsFixed(0)}'),
                      subtitle: Text(
                        '${DateFormat('MMM d, yyyy').format(txn.paidAt)}'
                        '${txn.method != null ? ' • ${txn.method}' : ''}'
                        '${txn.note != null ? ' • ${txn.note}' : ''}',
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
