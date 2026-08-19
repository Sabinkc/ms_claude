import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/load_more_footer.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../../core/widgets/sort_menu_button.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../models/fee_invoice.dart';
import '../../repository/fee_repository.dart';
import '../invoice_detail_screen.dart';
import 'invoice_form_screen.dart';

enum _StatusFilter { all, due, paid }

class FeeListScreen extends StatefulWidget {
  const FeeListScreen({super.key});

  @override
  State<FeeListScreen> createState() => _FeeListScreenState();
}

class _FeeListScreenState extends State<FeeListScreen> {
  static const _sortOptions = [
    SortOption('dueDate', 'Due date'),
    SortOption('amount', 'Amount'),
    SortOption('name', 'Student name'),
  ];

  static const _pageSize = 25;

  final _searchController = TextEditingController();
  String _query = '';
  _StatusFilter _statusFilter = _StatusFilter.all;
  String _sortBy = 'dueDate';
  int _limit = _pageSize;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<FeeInvoice> _applyFilters(List<FeeInvoice> invoices) {
    final filtered = invoices.where((i) {
      final matchesStatus = switch (_statusFilter) {
        _StatusFilter.all => true,
        _StatusFilter.due => !i.isPaid,
        _StatusFilter.paid => i.isPaid,
      };
      if (!matchesStatus) return false;
      if (_query.isEmpty) return true;
      return i.studentName.toLowerCase().contains(_query.toLowerCase());
    }).toList();
    filtered.sort((a, b) => switch (_sortBy) {
          'amount' => b.amount.compareTo(a.amount),
          'name' => a.studentName.compareTo(b.studentName),
          _ => a.dueDate.compareTo(b.dueDate),
        });
    return filtered;
  }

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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: SearchField(
                    controller: _searchController,
                    hintText: 'Search by student name',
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _statusFilter == _StatusFilter.all,
                    onSelected: (_) => setState(() => _statusFilter = _StatusFilter.all),
                  ),
                  ChoiceChip(
                    label: const Text('Due'),
                    selected: _statusFilter == _StatusFilter.due,
                    onSelected: (_) => setState(() => _statusFilter = _StatusFilter.due),
                  ),
                  ChoiceChip(
                    label: const Text('Paid'),
                    selected: _statusFilter == _StatusFilter.paid,
                    onSelected: (_) => setState(() => _statusFilter = _StatusFilter.paid),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: StreamBuilder<List<FeeInvoice>>(
              stream: sl<FeeRepository>().streamAll(limit: _limit),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load invoices: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final allInvoices = snapshot.data!;
                final hasMore = allInvoices.length >= _limit;
                if (allInvoices.isEmpty) {
                  return EmptyState(
                    icon: Icons.receipt_long_outlined,
                    message: 'No invoices yet.',
                    actionLabel: 'Add invoice',
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const InvoiceFormScreen()),
                    ),
                  );
                }
                final invoices = _applyFilters(allInvoices);
                if (invoices.isEmpty) {
                  return const EmptyState(icon: Icons.search_off, message: 'No invoices match your search.');
                }
                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: invoices.length + (hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      if (index == invoices.length) {
                        return LoadMoreFooter(
                          onLoadMore: () => setState(() => _limit += _pageSize),
                        );
                      }
                      final invoice = invoices[index];
                      return ListTile(
                        title: Text(invoice.studentName),
                        subtitle: Text(
                          '₹${invoice.amount.toStringAsFixed(0)} • Due ${DateFormat('MMM d, yyyy').format(invoice.dueDate)}',
                        ),
                        trailing: StatusChip(
                          label: invoice.isPaid ? 'Paid' : (invoice.isOverdue ? 'Overdue' : 'Due'),
                          tone: invoice.isPaid
                              ? StatusTone.positive
                              : (invoice.isOverdue ? StatusTone.negative : StatusTone.warning),
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => InvoiceDetailScreen(invoice: invoice, canRecordPayment: true),
                          ),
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
