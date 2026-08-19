import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/load_more_footer.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/sort_menu_button.dart';
import '../models/assignment.dart';

/// Shared by teacher and student. The two roles list assignments from
/// different queries (teacher: assignments they created; student: assignments
/// across their enrolled batches) so the caller supplies the already-scoped
/// [assignmentsStreamBuilder] rather than this screen re-deriving it, unlike
/// MaterialBrowseScreen/NoticeFeedScreen which both only ever scope by
/// batchIds. It's a builder (not a flat Stream) so this screen can own the
/// growing pagination `limit` itself and resubscribe on "Load more".
class AssignmentListScreen extends StatefulWidget {
  const AssignmentListScreen({
    super.key,
    required this.assignmentsStreamBuilder,
    required this.onTapAssignment,
    this.canCreate = false,
    this.onCreate,
  });

  final Stream<List<Assignment>> Function({int? limit}) assignmentsStreamBuilder;
  final void Function(Assignment assignment) onTapAssignment;
  final bool canCreate;
  final VoidCallback? onCreate;

  @override
  State<AssignmentListScreen> createState() => _AssignmentListScreenState();
}

class _AssignmentListScreenState extends State<AssignmentListScreen> {
  static const _sortOptions = [
    SortOption('dueDate', 'Due date'),
    SortOption('title', 'Title (A-Z)'),
  ];

  static const _pageSize = 25;

  final _searchController = TextEditingController();
  String _query = '';
  String _sortBy = 'dueDate';
  int _limit = _pageSize;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Assignment> _applyFilter(List<Assignment> assignments) {
    final filtered = _query.isEmpty
        ? [...assignments]
        : assignments
            .where((a) =>
                a.title.toLowerCase().contains(_query.toLowerCase()) ||
                a.batchName.toLowerCase().contains(_query.toLowerCase()))
            .toList();
    filtered.sort((a, b) => _sortBy == 'title'
        ? a.title.compareTo(b.title)
        : a.dueDate.compareTo(b.dueDate));
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Assignments')),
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
                    hintText: 'Search assignments',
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
            child: StreamBuilder<List<Assignment>>(
              stream: widget.assignmentsStreamBuilder(limit: _limit),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load assignments: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final allAssignments = snapshot.data!;
                final hasMore = allAssignments.length >= _limit;
                if (allAssignments.isEmpty) {
                  return EmptyState(
                    icon: Icons.assignment_outlined,
                    message: 'No assignments yet.',
                    actionLabel: widget.canCreate ? 'Create assignment' : null,
                    onAction: widget.canCreate ? widget.onCreate : null,
                  );
                }
                final assignments = _applyFilter(allAssignments);
                if (assignments.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off,
                    message: 'No assignments match your search.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: assignments.length + (hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      if (index == assignments.length) {
                        return LoadMoreFooter(
                          onLoadMore: () => setState(() => _limit += _pageSize),
                        );
                      }
                      final assignment = assignments[index];
                      final isOverdue = assignment.dueDate.isBefore(DateTime.now());
                      return ListTile(
                        leading: Icon(
                          Icons.assignment_outlined,
                          color: isOverdue ? Theme.of(context).colorScheme.error : null,
                        ),
                        title: Text(assignment.title),
                        subtitle: Text(
                          '${assignment.batchName} • Due ${DateFormat('MMM d, yyyy').format(assignment.dueDate)}',
                        ),
                        trailing: assignment.hasAttachment
                            ? Icon(Icons.attach_file, size: 18, color: Theme.of(context).colorScheme.outline)
                            : null,
                        onTap: () => widget.onTapAssignment(assignment),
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
