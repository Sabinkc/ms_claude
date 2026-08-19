import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/load_more_footer.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/sort_menu_button.dart';
import '../models/class_update.dart';

/// Shared by teacher and student, same split as AssignmentListScreen: the
/// caller supplies the already-scoped [classUpdatesStreamBuilder] as a
/// builder so this screen can own the growing pagination `limit`.
class ClassUpdateListScreen extends StatefulWidget {
  const ClassUpdateListScreen({
    super.key,
    required this.classUpdatesStreamBuilder,
    this.canCreate = false,
    this.onCreate,
  });

  final Stream<List<ClassUpdate>> Function({int? limit}) classUpdatesStreamBuilder;
  final bool canCreate;
  final VoidCallback? onCreate;

  @override
  State<ClassUpdateListScreen> createState() => _ClassUpdateListScreenState();
}

class _ClassUpdateListScreenState extends State<ClassUpdateListScreen> {
  static const _sortOptions = [
    SortOption('newest', 'Newest first'),
    SortOption('oldest', 'Oldest first'),
  ];

  static const _pageSize = 25;

  final _searchController = TextEditingController();
  String _query = '';
  String _sortBy = 'newest';
  int _limit = _pageSize;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ClassUpdate> _applyFilter(List<ClassUpdate> updates) {
    final filtered = _query.isEmpty
        ? [...updates]
        : updates
            .where((u) =>
                u.title.toLowerCase().contains(_query.toLowerCase()) ||
                u.batchName.toLowerCase().contains(_query.toLowerCase()))
            .toList();
    filtered.sort((a, b) => _sortBy == 'oldest'
        ? a.classDate.compareTo(b.classDate)
        : b.classDate.compareTo(a.classDate));
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Class Updates')),
      floatingActionButton: widget.canCreate
          ? FloatingActionButton(onPressed: widget.onCreate, child: const Icon(Icons.add))
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: SearchField(
                    controller: _searchController,
                    hintText: 'Search class updates',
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
            child: StreamBuilder<List<ClassUpdate>>(
              stream: widget.classUpdatesStreamBuilder(limit: _limit),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load class updates: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final allUpdates = snapshot.data!;
                final hasMore = allUpdates.length >= _limit;
                if (allUpdates.isEmpty) {
                  return EmptyState(
                    icon: Icons.today_outlined,
                    message: 'No class updates yet.',
                    actionLabel: widget.canCreate ? 'Post an update' : null,
                    onAction: widget.canCreate ? widget.onCreate : null,
                  );
                }
                final updates = _applyFilter(allUpdates);
                if (updates.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off,
                    message: 'No class updates match your search.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: updates.length + (hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index == updates.length) {
                        return LoadMoreFooter(
                          onLoadMore: () => setState(() => _limit += _pageSize),
                        );
                      }
                      final update = updates[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(update.title, style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 8),
                              Text(update.content),
                              const SizedBox(height: 8),
                              Text(
                                '${update.batchName} • ${update.teacherName} • '
                                '${DateFormat('MMM d, yyyy').format(update.classDate)}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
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
