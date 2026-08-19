import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/load_more_footer.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../batches/models/batch.dart';
import '../../models/attendance_record.dart';
import '../../repository/attendance_repository.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({super.key, required this.batch});

  final Batch batch;

  @override
  State<AttendanceHistoryScreen> createState() => _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  // Records, not days - kept generous since a single class day contributes
  // one record per roster student, so a small limit could visually cut a
  // day's group short (it self-corrects once more are loaded).
  static const _pageSize = 100;

  final _searchController = TextEditingController();
  String _query = '';
  int _limit = _pageSize;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('History • ${widget.batch.name}')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SearchField(
              controller: _searchController,
              hintText: 'Search by student name',
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<AttendanceRecord>>(
              stream: sl<AttendanceRepository>().streamForBatch(widget.batch.id, limit: _limit),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load attendance: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final allRecords = snapshot.data!;
                final hasMore = allRecords.length >= _limit;
                if (allRecords.isEmpty) {
                  return const EmptyState(message: 'No attendance marked yet for this batch.');
                }
                final records = _query.isEmpty
                    ? allRecords
                    : allRecords
                        .where((r) => r.studentName.toLowerCase().contains(_query.toLowerCase()))
                        .toList();
                if (records.isEmpty) {
                  return const EmptyState(icon: Icons.search_off, message: 'No students match your search.');
                }

                final byDay = <String, List<AttendanceRecord>>{};
                for (final record in records) {
                  final key = DateFormat('MMM d, yyyy').format(record.date);
                  byDay.putIfAbsent(key, () => []).add(record);
                }

                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    children: [
                      ...byDay.entries.map((entry) {
                        final present = entry.value.where((r) => r.status == AttendanceStatus.present).length;
                        return ExpansionTile(
                          title: Text(entry.key),
                          subtitle: Text('$present/${entry.value.length} present'),
                          children: entry.value
                              .map((r) => ListTile(
                                    title: Text(r.studentName),
                                    trailing: Text(AttendanceStatus.label(r.status)),
                                  ))
                              .toList(),
                        );
                      }),
                      if (hasMore)
                        LoadMoreFooter(onLoadMore: () => setState(() => _limit += _pageSize)),
                    ],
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
