import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/load_more_footer.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/sort_menu_button.dart';
import '../models/live_class.dart';

/// Shared by teacher and student, same split as AssignmentListScreen: the
/// caller supplies the already-scoped [liveClassesStreamBuilder] (teacher's
/// own schedule vs a student's enrolled batches) as a builder so this screen
/// can own the growing pagination `limit`. Tapping an item joins directly by
/// opening [LiveClass.meetingUrl] externally - there's no in-app video SDK,
/// this is purely a link-out like materials/notices already do.
class LiveClassListScreen extends StatefulWidget {
  const LiveClassListScreen({
    super.key,
    required this.liveClassesStreamBuilder,
    this.canCreate = false,
    this.onCreate,
  });

  final Stream<List<LiveClass>> Function({int? limit}) liveClassesStreamBuilder;
  final bool canCreate;
  final VoidCallback? onCreate;

  @override
  State<LiveClassListScreen> createState() => _LiveClassListScreenState();
}

class _LiveClassListScreenState extends State<LiveClassListScreen> {
  static const _sortOptions = [
    SortOption('upcoming', 'Soonest first'),
    SortOption('recent', 'Most recent first'),
  ];

  static const _pageSize = 25;

  final _searchController = TextEditingController();
  String _query = '';
  String _sortBy = 'upcoming';
  int _limit = _pageSize;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<LiveClass> _applyFilter(List<LiveClass> liveClasses) {
    final filtered = _query.isEmpty
        ? [...liveClasses]
        : liveClasses
            .where((c) =>
                c.title.toLowerCase().contains(_query.toLowerCase()) ||
                c.batchName.toLowerCase().contains(_query.toLowerCase()))
            .toList();
    filtered.sort((a, b) => _sortBy == 'recent'
        ? b.scheduledAt.compareTo(a.scheduledAt)
        : a.scheduledAt.compareTo(b.scheduledAt));
    return filtered;
  }

  Future<void> _join(BuildContext context, LiveClass liveClass) async {
    final uri = Uri.tryParse(liveClass.meetingUrl);
    final launched = uri == null ? false : await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not open the meeting link')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Live Classes')),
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
                    hintText: 'Search live classes',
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
            child: StreamBuilder<List<LiveClass>>(
              stream: widget.liveClassesStreamBuilder(limit: _limit),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load live classes: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final allLiveClasses = snapshot.data!;
                final hasMore = allLiveClasses.length >= _limit;
                if (allLiveClasses.isEmpty) {
                  return EmptyState(
                    icon: Icons.videocam_outlined,
                    message: 'No live classes scheduled yet.',
                    actionLabel: widget.canCreate ? 'Schedule a class' : null,
                    onAction: widget.canCreate ? widget.onCreate : null,
                  );
                }
                final liveClasses = _applyFilter(allLiveClasses);
                if (liveClasses.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off,
                    message: 'No live classes match your search.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: liveClasses.length + (hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      if (index == liveClasses.length) {
                        return LoadMoreFooter(
                          onLoadMore: () => setState(() => _limit += _pageSize),
                        );
                      }
                      final liveClass = liveClasses[index];
                      return ListTile(
                        leading: Icon(
                          Icons.videocam_outlined,
                          color: liveClass.isPast
                              ? Theme.of(context).colorScheme.outline
                              : Theme.of(context).colorScheme.primary,
                        ),
                        title: Text(liveClass.title),
                        subtitle: Text(
                          '${liveClass.batchName} • ${DateFormat('MMM d, yyyy h:mm a').format(liveClass.scheduledAt)}',
                        ),
                        trailing: liveClass.isPast
                            ? null
                            : FilledButton.tonal(
                                onPressed: () => _join(context, liveClass),
                                child: const Text('Join'),
                              ),
                        onTap: () => _join(context, liveClass),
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
