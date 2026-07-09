import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../models/fee_invoice.dart';
import '../../repository/fee_repository.dart';
import '../invoice_detail_screen.dart';
import 'invoice_form_screen.dart';

class FeeListScreen extends StatelessWidget {
  const FeeListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fees')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const InvoiceFormScreen()),
        ),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<FeeInvoice>>(
        stream: sl<FeeRepository>().streamAll(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(message: 'Could not load invoices: ${snapshot.error}');
          }
          if (!snapshot.hasData) {
            return const LoadingIndicator();
          }
          final invoices = snapshot.data!;
          if (invoices.isEmpty) {
            return const EmptyState(
              icon: Icons.receipt_long_outlined,
              message: 'No invoices yet.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: invoices.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final invoice = invoices[index];
              return ListTile(
                title: Text(invoice.studentName),
                subtitle: Text(
                  '₹${invoice.amount.toStringAsFixed(0)} • Due ${DateFormat('MMM d, yyyy').format(invoice.dueDate)}',
                ),
                trailing: Chip(
                  label: Text(invoice.isPaid ? 'Paid' : 'Due'),
                  backgroundColor: invoice.isPaid
                      ? Theme.of(context).colorScheme.primaryContainer
                      : invoice.isOverdue
                          ? Theme.of(context).colorScheme.errorContainer
                          : null,
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => InvoiceDetailScreen(invoice: invoice, canRecordPayment: true),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
