import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/providers/auth_provider.dart';
import '../../batches/models/batch.dart';
import '../../batches/repository/batch_repository.dart';
import '../repository/assignment_repository.dart';

class AssignmentFormScreen extends StatefulWidget {
  const AssignmentFormScreen({super.key});

  @override
  State<AssignmentFormScreen> createState() => _AssignmentFormScreenState();
}

class _AssignmentFormScreenState extends State<AssignmentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  Batch? _selectedBatch;
  String? _selectedBatchId;
  DateTime? _dueDate;
  File? _pickedFile;
  String? _pickedFileType;
  String? _pickedFileName;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() => _dueDate = picked);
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedBatch == null || _dueDate == null) {
      setState(() => _errorMessage = 'Pick a batch and a due date.');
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
      await sl<AssignmentRepository>().createAssignment(
        batchId: _selectedBatch!.id,
        batchName: _selectedBatch!.name,
        teacherId: user.uid,
        teacherName: user.name,
        title: _title.text.trim(),
        description: _description.text.trim(),
        dueDate: _dueDate!,
        attachmentUrl: attachmentUrl,
        attachmentType: attachmentUrl != null ? _pickedFileType : null,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() => _errorMessage = '$e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final teacherId = context.read<AuthProvider>().appUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('New Assignment')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader(label: 'Assignment'),
              AppTextField(
                label: 'Title',
                controller: _title,
                validator: Validators.required,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Description',
                controller: _description,
                validator: Validators.required,
              ),
              const SizedBox(height: 12),
              StreamBuilder<List<Batch>>(
                stream: sl<BatchRepository>().streamBatchesForTeacher(teacherId),
                builder: (context, snapshot) {
                  final batches = snapshot.data ?? const <Batch>[];
                  final batchIds = batches.map((b) => b.id).toSet();
                  final currentValue = batchIds.contains(_selectedBatchId) ? _selectedBatchId : null;
                  return DropdownButtonFormField<String>(
                    initialValue: currentValue,
                    decoration: const InputDecoration(labelText: 'Batch', border: OutlineInputBorder()),
                    items: batches
                        .map((b) => DropdownMenuItem(value: b.id, child: Text(b.name)))
                        .toList(),
                    onChanged: (id) {
                      setState(() {
                        _selectedBatchId = id;
                        _selectedBatch = id == null ? null : batches.firstWhere((b) => b.id == id);
                      });
                    },
                  );
                },
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _pickDueDate,
                icon: const Icon(Icons.event_outlined),
                label: Text(
                  _dueDate == null
                      ? 'Set due date'
                      : 'Due ${DateFormat('MMM d, yyyy').format(_dueDate!)}',
                ),
              ),
              const SizedBox(height: 12),
              if (_pickedFileName == null)
                OutlinedButton.icon(
                  onPressed: _pickAttachment,
                  icon: const Icon(Icons.attach_file),
                  label: const Text('Attach file (optional)'),
                )
              else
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
                ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Create',
                isLoading: _isSubmitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
