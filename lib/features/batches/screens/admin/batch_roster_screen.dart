import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../../core/widgets/sort_menu_button.dart';
import '../../../people/models/student_profile.dart';
import '../../../people/repository/people_repository.dart';
import '../../models/batch.dart';

class BatchRosterScreen extends StatefulWidget {
  const BatchRosterScreen({super.key, required this.batch});

  final Batch batch;

  @override
  State<BatchRosterScreen> createState() => _BatchRosterScreenState();
}

class _BatchRosterScreenState extends State<BatchRosterScreen> {
  static const _sortOptions = [
    SortOption('name', 'Name (A-Z)'),
    SortOption('code', 'Student code'),
  ];

  final _searchController = TextEditingController();
  String _query = '';
  String _sortBy = 'name';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<StudentProfile> _applyFilter(List<StudentProfile> roster) {
    final filtered = _query.isEmpty
        ? [...roster]
        : roster
            .where((s) => s.name.toLowerCase().contains(_query.toLowerCase()) ||
                s.studentCode.toLowerCase().contains(_query.toLowerCase()))
            .toList();
    filtered.sort((a, b) => switch (_sortBy) {
          'code' => a.studentCode.compareTo(b.studentCode),
          _ => a.name.compareTo(b.name),
        });
    return filtered;
  }

  Future<void> _removeStudent(
    BuildContext context,
    PeopleRepository repository,
    StudentProfile student,
  ) async {
    final confirmed = await confirmDialog(
      context,
      title: 'Remove from batch?',
      message: '${student.name} will be removed from ${widget.batch.name}. Their attendance/assignment history is kept.',
      confirmLabel: 'Remove',
      isDestructive: true,
    );
    if (!confirmed) return;
    await repository.removeStudentFromBatch(student.uid, widget.batch.id);
  }

  @override
  Widget build(BuildContext context) {
    final repository = sl<PeopleRepository>();

    return Scaffold(
      appBar: AppBar(title: Text('${widget.batch.name} roster')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddStudentSheet(context, repository),
        child: const Icon(Icons.person_add_alt),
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
                    hintText: 'Search roster',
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
            child: StreamBuilder<List<StudentProfile>>(
              stream: repository.streamBatchRoster(widget.batch.id),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load roster: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final allRoster = snapshot.data!;
                if (allRoster.isEmpty) {
                  return const EmptyState(
                    icon: Icons.person_add_alt,
                    message: 'No students assigned yet. Tap + to add one.',
                  );
                }
                final roster = _applyFilter(allRoster);
                if (roster.isEmpty) {
                  return const EmptyState(icon: Icons.search_off, message: 'No students match your search.');
                }
                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: roster.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final student = roster[index];
                      return ListTile(
                        title: Text(student.name),
                        subtitle: Text(student.studentCode),
                        trailing: IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          tooltip: 'Remove from batch',
                          onPressed: () => _removeStudent(context, repository, student),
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

  void _showAddStudentSheet(BuildContext context, PeopleRepository repository) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        expand: false,
        builder: (context, scrollController) {
          return StreamBuilder<List<StudentProfile>>(
            stream: repository.streamStudents(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const LoadingIndicator();
              }
              final candidates =
                  snapshot.data!.where((s) => !s.batchIds.contains(widget.batch.id)).toList();
              if (candidates.isEmpty) {
                return const EmptyState(message: 'All students are already in this batch.');
              }
              return ListView.builder(
                controller: scrollController,
                itemCount: candidates.length,
                itemBuilder: (context, index) {
                  final student = candidates[index];
                  return ListTile(
                    title: Text(student.name),
                    subtitle: Text(student.studentCode),
                    trailing: const Icon(Icons.add_circle_outline),
                    onTap: () async {
                      await repository.assignStudentToBatch(student.uid, widget.batch.id);
                      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                    },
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
