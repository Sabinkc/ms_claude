import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/services/cloudinary_service.dart';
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
  final _formKey = GlobalKey<FormState>();
  final _content = TextEditingController();
  File? _pickedFile;
  String? _pickedFileType;
  String? _pickedFileName;
  bool _isSubmitting = false;
  String? _errorMessage;
  bool _prefilled = false;

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _pickAttachment() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (result == null || result.files.single.path == null) return;
    setState(() {
      _pickedFile = File(result.files.single.path!);
      _pickedFileType = result.files.single.extension ?? 'file';
      _pickedFileName = result.files.single.name;
    });
  }

  void _clearAttachment() {
    setState(() {
      _pickedFile = null;
      _pickedFileType = null;
      _pickedFileName = null;
    });
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Could not open file')));
    }
  }

  Future<void> _submit(Submission? existing) async {
    if (!_formKey.currentState!.validate()) return;
    final hasExistingAttachment = existing?.hasAttachment ?? false;
    if (_content.text.trim().isEmpty && _pickedFile == null && !hasExistingAttachment) {
      setState(() => _errorMessage = 'Write an answer or attach a file.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final user = context.read<AuthProvider>().appUser!;
    try {
      String? attachmentUrl;
      if (_pickedFile != null) {
        attachmentUrl = await sl<CloudinaryService>().uploadFile(_pickedFile!);
      }
      await sl<AssignmentRepository>().submitAssignment(
        assignmentId: widget.assignment.id,
        studentId: user.uid,
        studentName: user.name,
        content: _content.text.trim(),
        attachmentUrl: attachmentUrl,
        attachmentType: attachmentUrl != null ? _pickedFileType : null,
      );
      if (mounted) {
        setState(() {
          _pickedFile = null;
          _pickedFileType = null;
          _pickedFileName = null;
        });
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
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(widget.assignment.description),
                  const SizedBox(height: 8),
                  Text(
                    'Due ${DateFormat('MMM d, yyyy').format(widget.assignment.dueDate)}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (widget.assignment.hasAttachment) ...[
                    const SizedBox(height: 12),
                    Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        leading: const Icon(Icons.attach_file),
                        title: const Text('Assignment attachment'),
                        subtitle: const Text('Tap to view'),
                        onTap: () => _openUrl(widget.assignment.attachmentUrl!),
                      ),
                    ),
                  ],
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
                    if (submission.hasAttachment) ...[
                      const SizedBox(height: 12),
                      Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          leading: const Icon(Icons.attach_file),
                          title: const Text('Your attachment'),
                          subtitle: const Text('Tap to view'),
                          onTap: () => _openUrl(submission.attachmentUrl!),
                        ),
                      ),
                    ],
                  ] else ...[
                    AppTextField(
                      label: 'Your answer',
                      controller: _content,
                      validator: (v) {
                        final hasExistingAttachment = submission?.hasAttachment ?? false;
                        if ((v == null || v.trim().isEmpty) &&
                            _pickedFile == null &&
                            !hasExistingAttachment) {
                          return 'Write an answer or attach a file';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    if (_pickedFileName != null)
                      Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          leading: const Icon(Icons.insert_drive_file_outlined),
                          title: Text(_pickedFileName!, overflow: TextOverflow.ellipsis),
                          trailing: IconButton(
                            icon: const Icon(Icons.close),
                            tooltip: 'Remove attachment',
                            onPressed: _clearAttachment,
                          ),
                        ),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: _pickAttachment,
                        icon: const Icon(Icons.attach_file),
                        label: Text(
                          (submission?.hasAttachment ?? false)
                              ? 'Replace attached file'
                              : 'Attach file (optional)',
                        ),
                      ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                    ],
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: submission == null ? 'Submit' : 'Resubmit',
                      isLoading: _isSubmitting,
                      onPressed: () => _submit(submission),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
