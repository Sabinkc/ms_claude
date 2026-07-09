import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../people/models/student_profile.dart';
import '../../../people/repository/people_repository.dart';
import '../../models/assignment.dart';
import '../../models/submission.dart';
import '../../repository/assignment_repository.dart';

class GradeSubmissionsScreen extends StatelessWidget {
  const GradeSubmissionsScreen({super.key, required this.assignment});

  final Assignment assignment;

  Future<void> _gradeDialog(BuildContext context, Submission submission) async {
    final gradeController = TextEditingController(text: submission.grade ?? '');
    final feedbackController = TextEditingController(text: submission.feedback ?? '');
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Grade ${submission.studentName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(submission.content),
            const SizedBox(height: 16),
            TextField(
              controller: gradeController,
              decoration: const InputDecoration(labelText: 'Grade'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: feedbackController,
              decoration: const InputDecoration(labelText: 'Feedback (optional)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != true || gradeController.text.trim().isEmpty) return;
    await sl<AssignmentRepository>().gradeSubmission(
      assignmentId: assignment.id,
      studentId: submission.studentId,
      grade: gradeController.text.trim(),
      feedback: feedbackController.text.trim().isEmpty ? null : feedbackController.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(assignment.title)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(assignment.description),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Submissions', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<StudentProfile>>(
              stream: sl<PeopleRepository>().streamBatchRoster(assignment.batchId),
              builder: (context, rosterSnapshot) {
                if (rosterSnapshot.hasError) {
                  return ErrorView(message: 'Could not load roster: ${rosterSnapshot.error}');
                }
                if (!rosterSnapshot.hasData) {
                  return const LoadingIndicator();
                }
                final roster = rosterSnapshot.data!;
                if (roster.isEmpty) {
                  return const EmptyState(message: 'No students assigned to this batch yet.');
                }
                return StreamBuilder<List<Submission>>(
                  stream: sl<AssignmentRepository>().streamSubmissions(assignment.id),
                  builder: (context, subSnapshot) {
                    if (subSnapshot.hasError) {
                      return ErrorView(message: 'Could not load submissions: ${subSnapshot.error}');
                    }
                    if (!subSnapshot.hasData) {
                      return const LoadingIndicator();
                    }
                    final submissionsByStudent = {
                      for (final s in subSnapshot.data!) s.studentId: s,
                    };
                    return ListView.separated(
                      itemCount: roster.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final student = roster[index];
                        final submission = submissionsByStudent[student.uid];
                        return ListTile(
                          title: Text(student.name),
                          subtitle: Text(
                            submission == null
                                ? 'Not submitted'
                                : submission.status == SubmissionStatus.graded
                                    ? 'Graded: ${submission.grade}'
                                    : 'Submitted, not graded',
                          ),
                          trailing: submission == null ? null : const Icon(Icons.chevron_right),
                          onTap: submission == null ? null : () => _gradeDialog(context, submission),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
