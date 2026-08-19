import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/load_more_footer.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/role_scaffold.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../models/batch.dart';
import '../../repository/batch_repository.dart';
import 'teacher_batch_detail_screen.dart';

class MyBatchesScreen extends StatefulWidget {
  const MyBatchesScreen({super.key});

  @override
  State<MyBatchesScreen> createState() => _MyBatchesScreenState();
}

class _MyBatchesScreenState extends State<MyBatchesScreen> {
  static const _pageSize = 25;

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
    final teacherId = context.read<AuthProvider>().appUser!.uid;
    final repository = sl<BatchRepository>();

    return RoleScaffold(
      title: 'My Batches',
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SearchField(
              controller: _searchController,
              hintText: 'Search batches',
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Batch>>(
              stream: repository.streamBatchesForTeacher(teacherId, limit: _limit),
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
                  return const EmptyState(
                    icon: Icons.groups_outlined,
                    message: 'No batches assigned to you yet.',
                  );
                }
                final batches = _query.isEmpty
                    ? allBatches
                    : allBatches
                        .where((b) =>
                            b.name.toLowerCase().contains(_query.toLowerCase()) ||
                            b.courseName.toLowerCase().contains(_query.toLowerCase()))
                        .toList();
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
                        subtitle: Text('${batch.courseName}\n${batch.scheduleSummary} • ${batch.room}'),
                        isThreeLine: true,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => TeacherBatchDetailScreen(batch: batch)),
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
