import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/salary_payment.dart';
import '../repository/salary_repository.dart';

/// Read-only payment history for the logged-in teacher/staff member -
/// shares the same SalaryPayment stream the admin list uses, just scoped
/// to `recipientId == self` via streamForRecipient.
class MySalaryScreen extends StatelessWidget {
  const MySalaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().appUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('My Salary')),
      body: StreamBuilder<List<SalaryPayment>>(
        stream: sl<SalaryRepository>().streamForRecipient(uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(message: 'Could not load salary history: ${snapshot.error}');
          }
          if (!snapshot.hasData) {
            return const LoadingIndicator();
          }
          final payments = snapshot.data!;
          if (payments.isEmpty) {
            return const EmptyState(
              icon: Icons.payments_outlined,
              message: 'No salary payments recorded yet.',
            );
          }
          final total = payments.fold<double>(0, (sum, p) => sum + p.amount);
          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(16),
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Total received', style: Theme.of(context).textTheme.bodyMedium),
                      Text(
                        '₹${total.toStringAsFixed(0)}',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: payments.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final payment = payments[index];
                    return ListTile(
                      title: Text(DateFormat('MMMM yyyy').format(payment.forMonth)),
                      subtitle: Text(
                        'Paid ${DateFormat('MMM d, yyyy').format(payment.paidAt)}'
                        '${payment.note != null ? ' • ${payment.note}' : ''}',
                      ),
                      trailing: Text(
                        '₹${payment.amount.toStringAsFixed(0)}',
                        style: Theme.of(context).textTheme.titleMedium,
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
