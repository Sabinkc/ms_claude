import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../models/assignment.dart';

/// Shared by teacher and student. The two roles list assignments from
/// different queries (teacher: assignments they created; student: assignments
/// across their enrolled batches) so the caller supplies the already-scoped
/// [assignmentsStream] rather than this screen re-deriving it, unlike
/// MaterialBrowseScreen/NoticeFeedScreen which both only ever scope by
/// batchIds.
class AssignmentListScreen extends StatelessWidget {
  const AssignmentListScreen({
    super.key,
    required this.assignmentsStream,
    required this.onTapAssignment,
    this.canCreate = false,
    this.onCreate,
  });

  final Stream<List<Assignment>> assignmentsStream;
  final void Function(Assignment assignment) onTapAssignment;
  final bool canCreate;
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Assignments')),
      floatingActionButton: canCreate
          ? FloatingActionButton(onPressed: onCreate, child: const Icon(Icons.add))
          : null,
      body: StreamBuilder<List<Assignment>>(
        stream: assignmentsStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(message: 'Could not load assignments: ${snapshot.error}');
          }
          if (!snapshot.hasData) {
            return const LoadingIndicator();
          }
          final assignments = snapshot.data!;
          if (assignments.isEmpty) {
            return const EmptyState(
              icon: Icons.assignment_outlined,
              message: 'No assignments yet.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: assignments.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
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
                onTap: () => onTapAssignment(assignment),
              );
            },
          );
        },
      ),
    );
  }
}
