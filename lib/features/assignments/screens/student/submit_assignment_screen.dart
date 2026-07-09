import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../models/assignment.dart';
import '../../models/submission.dart';
import '../../repository/assignment_repository.dart';

class SubmitAssignmentScreen extends StatefulWidget {
  const SubmitAssignmentScreen({super.key, required this.assignment});

  final Assignment assignment;

  @override
  State<SubmitAssignmentScreen> createState() => _SubmitAssignmentScreenState();
}

class _SubmitAssignmentScreenState extends State<SubmitAssignmentScreen> {
  final _content = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;
  bool _prefilled = false;

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_content.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Write an answer before submitting.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final user = context.read<AuthProvider>().appUser!;
    try {
      await sl<AssignmentRepository>().submitAssignment(
        assignmentId: widget.assignment.id,
        studentId: user.uid,
        studentName: user.name,
        content: _content.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Submitted')),
        );
      }
    } catch (e) {
      setState(() => _errorMessage = '$e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final studentId = context.read<AuthProvider>().appUser!.uid;
    return Scaffold(
      appBar: AppBar(title: Text(widget.assignment.title)),
      body: StreamBuilder<Submission?>(
        stream: sl<AssignmentRepository>().streamMySubmission(widget.assignment.id, studentId),
        builder: (context, snapshot) {
          final submission = snapshot.data;
          if (submission != null && !_prefilled) {
            _prefilled = true;
            _content.text = submission.content;
          }
          final isGraded = submission?.status == SubmissionStatus.graded;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(widget.assignment.description),
                const SizedBox(height: 8),
                Text(
                  'Due ${DateFormat('MMM d, yyyy').format(widget.assignment.dueDate)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 24),
                if (isGraded) ...[
                  Card(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Grade: ${submission!.grade}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (submission.feedback != null && submission.feedback!.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(submission.feedback!),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Your answer', style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Text(submission.content),
                ] else ...[
                  AppTextField(label: 'Your answer', controller: _content),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                  const SizedBox(height: 16),
                  PrimaryButton(
                    label: submission == null ? 'Submit' : 'Resubmit',
                    isLoading: _isSubmitting,
                    onPressed: _submit,
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
