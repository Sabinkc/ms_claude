import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/load_more_footer.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../../core/widgets/sort_menu_button.dart';
import '../../models/salary_payment.dart';
import '../../repository/salary_repository.dart';
import 'salary_form_screen.dart';

class SalaryListScreen extends StatefulWidget {
  const SalaryListScreen({super.key});

  @override
  State<SalaryListScreen> createState() => _SalaryListScreenState();
}

class _SalaryListScreenState extends State<SalaryListScreen> {
  static const _sortOptions = [
    SortOption('recent', 'Most recent first'),
    SortOption('amount', 'Amount'),
    SortOption('name', 'Recipient name'),
  ];

  static const _pageSize = 25;

  final _searchController = TextEditingController();
  String _query = '';
  String _sortBy = 'recent';
  int _limit = _pageSize;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<SalaryPayment> _applyFilter(List<SalaryPayment> payments) {
    final filtered = _query.isEmpty
        ? [...payments]
        : payments.where((p) => p.recipientName.toLowerCase().contains(_query.toLowerCase())).toList();
    filtered.sort((a, b) => switch (_sortBy) {
          'amount' => b.amount.compareTo(a.amount),
          'name' => a.recipientName.compareTo(b.recipientName),
          _ => b.paidAt.compareTo(a.paidAt),
        });
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Salary')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const SalaryFormScreen()),
        ),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: SearchField(
                    controller: _searchController,
                    hintText: 'Search by recipient name',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                SortMenuButton(
                  options: _sortOptions,
                  selected: _sortBy,
                  onSelected: (value) => setState(() => _sortBy = value),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<SalaryPayment>>(
              stream: sl<SalaryRepository>().streamAll(limit: _limit),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load salary payments: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final allPayments = snapshot.data!;
                final hasMore = allPayments.length >= _limit;
                if (allPayments.isEmpty) {
                  return EmptyState(
                    icon: Icons.payments_outlined,
                    message: 'No salary payments recorded yet.',
                    actionLabel: 'Record payment',
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SalaryFormScreen()),
                    ),
                  );
                }
                final payments = _applyFilter(allPayments);
                if (payments.isEmpty) {
                  return const EmptyState(icon: Icons.search_off, message: 'No payments match your search.');
                }
                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: payments.length + (hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      if (index == payments.length) {
                        return LoadMoreFooter(
                          onLoadMore: () => setState(() => _limit += _pageSize),
                        );
                      }
                      final payment = payments[index];
                      return ListTile(
                        title: Text(payment.recipientName),
                        subtitle: Text(
                          '${DateFormat('MMMM yyyy').format(payment.forMonth)} • '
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
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
