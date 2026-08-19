import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/load_more_footer.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../../core/widgets/sort_menu_button.dart';
import '../../models/expense.dart';
import '../../repository/expense_repository.dart';
import 'expense_form_screen.dart';

class ExpenseListScreen extends StatefulWidget {
  const ExpenseListScreen({super.key});

  @override
  State<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends State<ExpenseListScreen> {
  static const _sortOptions = [
    SortOption('recent', 'Most recent first'),
    SortOption('amount', 'Amount'),
  ];

  static const _pageSize = 25;

  final _searchController = TextEditingController();
  String _query = '';
  String? _categoryFilter;
  String _sortBy = 'recent';
  int _limit = _pageSize;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Expense> _applyFilters(List<Expense> expenses) {
    final filtered = expenses.where((e) {
      if (_categoryFilter != null && e.category != _categoryFilter) return false;
      if (_query.isEmpty) return true;
      return e.description.toLowerCase().contains(_query.toLowerCase());
    }).toList();
    filtered.sort((a, b) => _sortBy == 'amount'
        ? b.amount.compareTo(a.amount)
        : b.date.compareTo(a.date));
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Expenses')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ExpenseFormScreen()),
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
                    hintText: 'Search by description',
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
                    selected: _categoryFilter == null,
                    onSelected: (_) => setState(() => _categoryFilter = null),
                  ),
                  ...ExpenseCategory.all.map(
                    (c) => ChoiceChip(
                      label: Text(ExpenseCategory.label(c)),
                      selected: _categoryFilter == c,
                      onSelected: (_) => setState(() => _categoryFilter = c),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: StreamBuilder<List<Expense>>(
              stream: sl<ExpenseRepository>().streamAll(limit: _limit),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load expenses: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final allExpenses = snapshot.data!;
                final hasMore = allExpenses.length >= _limit;
                if (allExpenses.isEmpty) {
                  return EmptyState(
                    icon: Icons.receipt_outlined,
                    message: 'No expenses recorded yet.',
                    actionLabel: 'Record expense',
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ExpenseFormScreen()),
                    ),
                  );
                }
                final expenses = _applyFilters(allExpenses);
                if (expenses.isEmpty) {
                  return const EmptyState(icon: Icons.search_off, message: 'No expenses match your search.');
                }
                final total = expenses.fold<double>(0, (sum, e) => sum + e.amount);
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          hasMore
                              ? 'Total loaded so far: ₹${total.toStringAsFixed(0)}'
                              : 'Total: ₹${total.toStringAsFixed(0)}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () async => setState(() {}),
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: expenses.length + (hasMore ? 1 : 0),
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            if (index == expenses.length) {
                              return LoadMoreFooter(
                                onLoadMore: () => setState(() => _limit += _pageSize),
                              );
                            }
                            final expense = expenses[index];
                            return ListTile(
                              title: Text(expense.description),
                              subtitle: Text(
                                '${ExpenseCategory.label(expense.category)} • '
                                '${DateFormat('MMM d, yyyy').format(expense.date)}',
                              ),
                              trailing: Text(
                                '₹${expense.amount.toStringAsFixed(0)}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
