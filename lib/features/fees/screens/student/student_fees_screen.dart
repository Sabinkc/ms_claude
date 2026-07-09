import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../models/fee_invoice.dart';
import '../../repository/fee_repository.dart';
import '../invoice_detail_screen.dart';

class StudentFeesScreen extends StatelessWidget {
  const StudentFeesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final studentId = context.read<AuthProvider>().appUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Fees')),
      body: StreamBuilder<List<FeeInvoice>>(
        stream: sl<FeeRepository>().streamForStudent(studentId),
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

          final dueInvoices = invoices.where((i) => !i.isPaid).toList();
          final totalDue = dueInvoices.fold<double>(0, (sum, i) => sum + i.amount);
          final hasOverdue = dueInvoices.any((i) => i.isOverdue);

          return Column(
            children: [
              if (dueInvoices.isNotEmpty)
                Card(
                  margin: const EdgeInsets.all(16),
                  color: hasOverdue
                      ? Theme.of(context).colorScheme.errorContainer
                      : Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total due', style: Theme.of(context).textTheme.bodyMedium),
                            Text(
                              '₹${totalDue.toStringAsFixed(0)}',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                          ],
                        ),
                        if (hasOverdue)
                          Icon(Icons.warning_amber, color: Theme.of(context).colorScheme.error),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: ListView.separated(
                  itemCount: invoices.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final invoice = invoices[index];
                    return ListTile(
                      title: Text(invoice.description.isEmpty ? 'Invoice' : invoice.description),
                      subtitle: Text(
                        '₹${invoice.amount.toStringAsFixed(0)} • Due ${DateFormat('MMM d, yyyy').format(invoice.dueDate)}',
                      ),
                      trailing: Chip(label: Text(invoice.isPaid ? 'Paid' : 'Due')),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => InvoiceDetailScreen(invoice: invoice)),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
