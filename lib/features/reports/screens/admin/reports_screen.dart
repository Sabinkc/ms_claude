import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../../expenses/models/expense.dart';
import '../../../expenses/repository/expense_repository.dart';
import '../../../fees/models/fee_transaction.dart';
import '../../../fees/repository/fee_repository.dart';
import '../../../salary/models/salary_payment.dart';
import '../../../salary/repository/salary_repository.dart';

class _MonthBucket {
  _MonthBucket(this.month);
  final DateTime month;
  double income = 0;
  double outflow = 0;
}

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: StreamBuilder<List<FeeTransaction>>(
        stream: sl<FeeRepository>().streamAllTransactions(),
        builder: (context, incomeSnapshot) {
          return StreamBuilder<List<Expense>>(
            stream: sl<ExpenseRepository>().streamAll(),
            builder: (context, expenseSnapshot) {
              return StreamBuilder<List<SalaryPayment>>(
                stream: sl<SalaryRepository>().streamAll(),
                builder: (context, salarySnapshot) {
                  if (!incomeSnapshot.hasData || !expenseSnapshot.hasData || !salarySnapshot.hasData) {
                    return const LoadingIndicator();
                  }
                  return _ReportsBody(
                    transactions: incomeSnapshot.data!,
                    expenses: expenseSnapshot.data!,
                    salaries: salarySnapshot.data!,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _ReportsBody extends StatelessWidget {
  const _ReportsBody({
    required this.transactions,
    required this.expenses,
    required this.salaries,
  });

  final List<FeeTransaction> transactions;
  final List<Expense> expenses;
  final List<SalaryPayment> salaries;

  List<_MonthBucket> _monthlyBuckets() {
    final now = DateTime.now();
    final buckets = List.generate(6, (i) {
      final month = DateTime(now.year, now.month - (5 - i));
      return _MonthBucket(month);
    });

    _MonthBucket? bucketFor(DateTime date) {
      for (final bucket in buckets) {
        if (bucket.month.year == date.year && bucket.month.month == date.month) return bucket;
      }
      return null;
    }

    for (final t in transactions) {
      bucketFor(t.paidAt)?.income += t.amount;
    }
    for (final e in expenses) {
      bucketFor(e.date)?.outflow += e.amount;
    }
    for (final s in salaries) {
      bucketFor(s.paidAt)?.outflow += s.amount;
    }
    return buckets;
  }

  @override
  Widget build(BuildContext context) {
    final totalIncome = transactions.fold<double>(0, (sum, t) => sum + t.amount);
    final totalExpenses = expenses.fold<double>(0, (sum, e) => sum + e.amount);
    final totalSalaries = salaries.fold<double>(0, (sum, s) => sum + s.amount);
    final totalOutflow = totalExpenses + totalSalaries;
    final netProfit = totalIncome - totalOutflow;
    final buckets = _monthlyBuckets();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  label: 'Income',
                  value: totalIncome,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SummaryCard(
                  label: 'Outflow',
                  value: totalOutflow,
                  color: Theme.of(context).colorScheme.tertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            color: netProfit >= 0
                ? Theme.of(context).colorScheme.primaryContainer
                : Theme.of(context).colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Net profit / loss', style: Theme.of(context).textTheme.bodyMedium),
                      Text(
                        '${netProfit < 0 ? '-' : ''}₹${netProfit.abs().toStringAsFixed(0)}',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                  StatusChip(
                    label: netProfit >= 0 ? 'Profit' : 'Loss',
                    tone: netProfit >= 0 ? StatusTone.positive : StatusTone.negative,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text('Salaries paid: ₹${totalSalaries.toStringAsFixed(0)} (included in Outflow)',
                style: Theme.of(context).textTheme.bodySmall),
          ),
          const SizedBox(height: 24),
          Text('Last 6 months', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _Legend(),
          const SizedBox(height: 12),
          SizedBox(
            height: 220,
            child: _MonthlyBarChart(buckets: buckets),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value, required this.color});

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Text(label, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
            const SizedBox(height: 8),
            Text('₹${value.toStringAsFixed(0)}', style: Theme.of(context).textTheme.titleLarge),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: colorScheme.primary, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        const Text('Income'),
        const SizedBox(width: 20),
        Container(width: 10, height: 10, decoration: BoxDecoration(color: colorScheme.tertiary, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        const Text('Outflow'),
      ],
    );
  }
}

class _MonthlyBarChart extends StatelessWidget {
  const _MonthlyBarChart({required this.buckets});

  final List<_MonthBucket> buckets;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final maxValue = buckets
        .expand((b) => [b.income, b.outflow])
        .fold<double>(0, (max, v) => v > max ? v : max);
    final chartMax = maxValue == 0 ? 100.0 : maxValue * 1.2;

    return BarChart(
      BarChartData(
        maxY: chartMax,
        alignment: BarChartAlignment.spaceAround,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final label = rodIndex == 0 ? 'Income' : 'Outflow';
              return BarTooltipItem(
                '$label\n₹${rod.toY.toStringAsFixed(0)}',
                const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= buckets.length) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    DateFormat('MMM').format(buckets[index].month),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(buckets.length, (i) {
          final bucket = buckets[i];
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: bucket.income,
                color: colorScheme.primary,
                width: 8,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
              BarChartRodData(
                toY: bucket.outflow,
                color: colorScheme.tertiary,
                width: 8,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ],
            barsSpace: 4,
          );
        }),
      ),
    );
  }
}
