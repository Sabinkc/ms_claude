import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/load_more_footer.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../batches/models/batch.dart';
import '../../../batches/repository/batch_repository.dart';
import '../teacher/attendance_history_screen.dart';

/// Admin entry point into attendance: pick a batch, then reuse the same
/// batch-scoped history view the teacher side already has (it has no
/// role-specific logic - it just streams AttendanceRepository.streamForBatch,
/// which admin already has read access to per firestore.rules).
class AdminAttendanceScreen extends StatefulWidget {
  const AdminAttendanceScreen({super.key});

  @override
  State<AdminAttendanceScreen> createState() => _AdminAttendanceScreenState();
}

class _AdminAttendanceScreenState extends State<AdminAttendanceScreen> {
  static const _pageSize = 25;

  final _searchController = TextEditingController();
  String _query = '';
  int _limit = _pageSize;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Batch> _applyFilter(List<Batch> batches) {
    if (_query.isEmpty) return batches;
    final q = _query.toLowerCase();
    return batches
        .where((b) =>
            b.name.toLowerCase().contains(q) ||
            b.courseName.toLowerCase().contains(q) ||
            b.teacherName.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SearchField(
              controller: _searchController,
              hintText: 'Search by batch, course, or teacher',
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Batch>>(
              stream: sl<BatchRepository>().streamBatches(limit: _limit),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load batches: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final allBatches = snapshot.data!;
                final hasMore = allBatches.length >= _limit;
                if (allBatches.isEmpty) {
                  return const EmptyState(icon: Icons.groups_outlined, message: 'No batches yet.');
                }
                final batches = _applyFilter(allBatches);
                if (batches.isEmpty) {
                  return const EmptyState(icon: Icons.search_off, message: 'No batches match your search.');
                }
                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: batches.length + (hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      if (index == batches.length) {
                        return LoadMoreFooter(
                          onLoadMore: () => setState(() => _limit += _pageSize),
                        );
                      }
                      final batch = batches[index];
                      return ListTile(
                        title: Text(batch.name),
                        subtitle: Text('${batch.courseName} • ${batch.teacherName}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => AttendanceHistoryScreen(batch: batch)),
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
