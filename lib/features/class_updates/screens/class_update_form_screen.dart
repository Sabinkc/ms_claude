import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/providers/auth_provider.dart';
import '../../batches/models/batch.dart';
import '../../batches/repository/batch_repository.dart';
import '../repository/class_update_repository.dart';

class ClassUpdateFormScreen extends StatefulWidget {
  const ClassUpdateFormScreen({super.key});

  @override
  State<ClassUpdateFormScreen> createState() => _ClassUpdateFormScreenState();
}

class _ClassUpdateFormScreenState extends State<ClassUpdateFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _content = TextEditingController();
  Batch? _selectedBatch;
  String? _selectedBatchId;
  DateTime _classDate = DateTime.now();
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _classDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() => _classDate = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedBatch == null) {
      setState(() => _errorMessage = 'Pick a batch.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final user = context.read<AuthProvider>().appUser!;
    try {
      await sl<ClassUpdateRepository>().createClassUpdate(
        batchId: _selectedBatch!.id,
        batchName: _selectedBatch!.name,
        teacherId: user.uid,
        teacherName: user.name,
        title: _title.text.trim(),
        content: _content.text.trim(),
        classDate: _classDate,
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
      appBar: AppBar(title: const Text('Post Class Update')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader(label: 'Update'),
              AppTextField(
                label: 'Title (e.g. Topics covered)',
                controller: _title,
                validator: Validators.required,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Details',
                controller: _content,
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
                onPressed: _pickDate,
                icon: const Icon(Icons.event_outlined),
                label: Text('Class date: ${DateFormat('MMM d, yyyy').format(_classDate)}'),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Post update',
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
