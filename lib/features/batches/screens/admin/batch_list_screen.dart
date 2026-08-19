import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/load_more_footer.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../../core/widgets/sort_menu_button.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../models/batch.dart';
import '../../repository/batch_repository.dart';
import 'batch_form_screen.dart';
import 'batch_roster_screen.dart';

enum _StatusFilter { all, active, inactive }

class BatchListScreen extends StatefulWidget {
  const BatchListScreen({super.key});

  @override
  State<BatchListScreen> createState() => _BatchListScreenState();
}

class _BatchListScreenState extends State<BatchListScreen> {
  static const _sortOptions = [
    SortOption('name', 'Name (A-Z)'),
    SortOption('course', 'Course'),
    SortOption('teacher', 'Teacher'),
  ];

  static const _pageSize = 25;

  final _searchController = TextEditingController();
  String _query = '';
  _StatusFilter _statusFilter = _StatusFilter.all;
  String? _shiftFilter;
  String _sortBy = 'name';
  int _limit = _pageSize;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Batch> _applyFilters(List<Batch> batches) {
    final filtered = batches.where((b) {
      final matchesStatus = switch (_statusFilter) {
        _StatusFilter.all => true,
        _StatusFilter.active => b.isActive,
        _StatusFilter.inactive => !b.isActive,
      };
      if (!matchesStatus) return false;
      if (_shiftFilter != null && b.shift != _shiftFilter) return false;
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return b.name.toLowerCase().contains(q) ||
          b.courseName.toLowerCase().contains(q) ||
          b.teacherName.toLowerCase().contains(q);
    }).toList();
    filtered.sort((a, b) => switch (_sortBy) {
          'course' => a.courseName.compareTo(b.courseName),
          'teacher' => a.teacherName.compareTo(b.teacherName),
          _ => a.name.compareTo(b.name),
        });
    return filtered;
  }

  Future<void> _toggleActive(BuildContext context, BatchRepository repository, Batch batch) async {
    if (batch.isActive) {
      final confirmed = await confirmDialog(
        context,
        title: 'Deactivate batch?',
        message: '${batch.name} will be hidden from active batch lists. Its roster and history are kept.',
        confirmLabel: 'Deactivate',
        isDestructive: true,
      );
      if (!confirmed) return;
    }
    await repository.setBatchActive(batch.id, !batch.isActive);
  }

  @override
  Widget build(BuildContext context) {
    final repository = sl<BatchRepository>();

    return Scaffold(
      appBar: AppBar(title: const Text('Batches')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const BatchFormScreen()),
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
                    hintText: 'Search by batch, course, or teacher',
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
                    label: const Text('Active'),
                    selected: _statusFilter == _StatusFilter.active,
                    onSelected: (_) => setState(() => _statusFilter = _StatusFilter.active),
                  ),
                  ChoiceChip(
                    label: const Text('Inactive'),
                    selected: _statusFilter == _StatusFilter.inactive,
                    onSelected: (_) => setState(() => _statusFilter = _StatusFilter.inactive),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All shifts'),
                    selected: _shiftFilter == null,
                    onSelected: (_) => setState(() => _shiftFilter = null),
                  ),
                  ...Shift.all.map(
                    (shift) => ChoiceChip(
                      label: Text(Shift.label(shift)),
                      selected: _shiftFilter == shift,
                      onSelected: (_) => setState(() => _shiftFilter = shift),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: StreamBuilder<List<Batch>>(
              stream: repository.streamBatches(limit: _limit),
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
                  return EmptyState(
                    icon: Icons.groups_outlined,
                    message: 'No batches yet.',
                    actionLabel: 'Add batch',
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const BatchFormScreen()),
                    ),
                  );
                }
                final batches = _applyFilters(allBatches);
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
                        subtitle: Text(
                          '${batch.courseName} • ${batch.teacherName}\n${batch.scheduleSummary} • ${batch.room}',
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StatusChip(
                              label: batch.isActive ? 'Active' : 'Inactive',
                              tone: batch.isActive ? StatusTone.positive : StatusTone.neutral,
                            ),
                            PopupMenuButton<String>(
                              itemBuilder: (context) => [
                                const PopupMenuItem(value: 'roster', child: Text('Manage roster')),
                                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                PopupMenuItem(
                                  value: 'toggle',
                                  child: Text(batch.isActive ? 'Deactivate' : 'Activate'),
                                ),
                              ],
                              onSelected: (action) {
                                switch (action) {
                                  case 'roster':
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => BatchRosterScreen(batch: batch),
                                      ),
                                    );
                                  case 'edit':
                                    Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => BatchFormScreen(existing: batch)),
                                    );
                                  case 'toggle':
                                    _toggleActive(context, repository, batch);
                                }
                              },
                            ),
                          ],
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => BatchRosterScreen(batch: batch)),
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
