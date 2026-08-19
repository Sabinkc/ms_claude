import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../people/models/student_profile.dart';
import '../../../people/repository/people_repository.dart';
import '../../models/assignment.dart';
import '../../models/submission.dart';
import '../../repository/assignment_repository.dart';

class GradeSubmissionsScreen extends StatefulWidget {
  const GradeSubmissionsScreen({super.key, required this.assignment});

  final Assignment assignment;

  @override
  State<GradeSubmissionsScreen> createState() => _GradeSubmissionsScreenState();
}

class _GradeSubmissionsScreenState extends State<GradeSubmissionsScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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
            if (submission.hasAttachment) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final uri = Uri.parse(submission.attachmentUrl!);
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
                icon: const Icon(Icons.attach_file),
                label: const Text('View attachment'),
              ),
            ],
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
      assignmentId: widget.assignment.id,
      studentId: submission.studentId,
      grade: gradeController.text.trim(),
      feedback: feedbackController.text.trim().isEmpty ? null : feedbackController.text.trim(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.assignment.title)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(widget.assignment.description),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SectionHeader(label: 'Submissions'),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SearchField(
              controller: _searchController,
              hintText: 'Search students',
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<StudentProfile>>(
              stream: sl<PeopleRepository>().streamBatchRoster(widget.assignment.batchId),
              builder: (context, rosterSnapshot) {
                if (rosterSnapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load roster: ${rosterSnapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }
                if (!rosterSnapshot.hasData) {
                  return const LoadingIndicator();
                }
                final allRoster = rosterSnapshot.data!;
                if (allRoster.isEmpty) {
                  return const EmptyState(message: 'No students assigned to this batch yet.');
                }
                final roster = _query.isEmpty
                    ? allRoster
                    : allRoster
                        .where((s) => s.name.toLowerCase().contains(_query.toLowerCase()))
                        .toList();
                if (roster.isEmpty) {
                  return const EmptyState(icon: Icons.search_off, message: 'No students match your search.');
                }
                return StreamBuilder<List<Submission>>(
                  stream: sl<AssignmentRepository>().streamSubmissions(widget.assignment.id),
                  builder: (context, subSnapshot) {
                    if (subSnapshot.hasError) {
                      return ErrorView(
                        message: 'Could not load submissions: ${subSnapshot.error}',
                        onRetry: () => setState(() {}),
                      );
                    }
                    if (!subSnapshot.hasData) {
                      return const LoadingIndicator();
                    }
                    final submissionsByStudent = {
                      for (final s in subSnapshot.data!) s.studentId: s,
                    };
                    return RefreshIndicator(
                      onRefresh: () async => setState(() {}),
                      child: ListView.separated(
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
                      ),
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
