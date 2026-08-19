import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/load_more_footer.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/sort_menu_button.dart';
import '../models/notice.dart';
import '../repository/notice_repository.dart';
import 'notice_form_screen.dart';

/// Shared across all three roles. [relevantBatchIds] scopes which
/// batch-audience notices show up: a student's enrolled batches, or a
/// teacher's assigned batches. Admin passes null to see everything
/// unfiltered. [canPublish] controls whether the compose FAB shows.
class NoticeFeedScreen extends StatefulWidget {
  const NoticeFeedScreen({
    super.key,
    required this.relevantBatchIds,
    required this.canPublish,
  });

  final List<String>? relevantBatchIds;
  final bool canPublish;

  @override
  State<NoticeFeedScreen> createState() => _NoticeFeedScreenState();
}

class _NoticeFeedScreenState extends State<NoticeFeedScreen> {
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

  List<Notice> _applyFilter(List<Notice> notices) {
    final filtered = _query.isEmpty
        ? [...notices]
        : notices
            .where((n) =>
                n.title.toLowerCase().contains(_query.toLowerCase()) ||
                n.body.toLowerCase().contains(_query.toLowerCase()))
            .toList();
    filtered.sort((a, b) => _sortBy == 'oldest'
        ? a.createdAt.compareTo(b.createdAt)
        : b.createdAt.compareTo(a.createdAt));
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notices')),
      floatingActionButton: widget.canPublish
          ? FloatingActionButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NoticeFormScreen()),
              ),
              child: const Icon(Icons.add),
            )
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
                    hintText: 'Search notices',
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
            child: StreamBuilder<List<Notice>>(
              stream: sl<NoticeRepository>().streamAll(limit: _limit),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load notices: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final hasMore = snapshot.data!.length >= _limit;
                final scoped = widget.relevantBatchIds == null
                    ? snapshot.data!
                    : snapshot.data!
                        .where((n) => n.isVisibleForBatches(widget.relevantBatchIds!))
                        .toList();
                if (scoped.isEmpty) {
                  return const EmptyState(
                    icon: Icons.campaign_outlined,
                    message: 'No notices yet.',
                  );
                }
                final notices = _applyFilter(scoped);
                if (notices.isEmpty) {
                  return const EmptyState(icon: Icons.search_off, message: 'No notices match your search.');
                }
                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: notices.length + (hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index == notices.length) {
                        return LoadMoreFooter(
                          onLoadMore: () => setState(() => _limit += _pageSize),
                        );
                      }
                      final notice = notices[index];
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(notice.title, style: Theme.of(context).textTheme.titleMedium),
                              const SizedBox(height: 8),
                              Text(notice.body),
                              const SizedBox(height: 8),
                              Text(
                                '${notice.createdByName} • ${DateFormat('MMM d, yyyy').format(notice.createdAt)}'
                                '${notice.audience == NoticeAudience.batch ? ' • ${notice.targetName}' : ''}',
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
