import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../people/models/student_profile.dart';
import '../../../people/repository/people_repository.dart';
import '../../models/batch.dart';

class BatchRosterScreen extends StatelessWidget {
  const BatchRosterScreen({super.key, required this.batch});

  final Batch batch;

  @override
  Widget build(BuildContext context) {
    final repository = sl<PeopleRepository>();

    return Scaffold(
      appBar: AppBar(title: Text('${batch.name} roster')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddStudentSheet(context, repository),
        child: const Icon(Icons.person_add_alt),
      ),
      body: StreamBuilder<List<StudentProfile>>(
        stream: repository.streamBatchRoster(batch.id),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(message: 'Could not load roster: ${snapshot.error}');
          }
          if (!snapshot.hasData) {
            return const LoadingIndicator();
          }
          final roster = snapshot.data!;
          if (roster.isEmpty) {
            return const EmptyState(
              icon: Icons.person_add_alt,
              message: 'No students assigned yet. Tap + to add one.',
            );
          }
          return ListView.separated(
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
                  onPressed: () => repository.removeStudentFromBatch(student.uid, batch.id),
                ),
              );
            },
          );
        },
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
                  snapshot.data!.where((s) => !s.batchIds.contains(batch.id)).toList();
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
                      await repository.assignStudentToBatch(student.uid, batch.id);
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
