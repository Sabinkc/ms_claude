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
import '../repository/live_class_repository.dart';

class LiveClassFormScreen extends StatefulWidget {
  const LiveClassFormScreen({super.key});

  @override
  State<LiveClassFormScreen> createState() => _LiveClassFormScreenState();
}

class _LiveClassFormScreenState extends State<LiveClassFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _meetingUrl = TextEditingController();
  Batch? _selectedBatch;
  String? _selectedBatchId;
  DateTime? _scheduledAt;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _title.dispose();
    _meetingUrl.dispose();
    super.dispose();
  }

  Future<void> _pickSchedule() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _scheduledAt ?? now,
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: _scheduledAt != null ? TimeOfDay.fromDateTime(_scheduledAt!) : TimeOfDay.now(),
    );
    if (time == null) return;
    setState(() {
      _scheduledAt = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedBatch == null || _scheduledAt == null) {
      setState(() => _errorMessage = 'Pick a batch and a date/time.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final user = context.read<AuthProvider>().appUser!;
    try {
      await sl<LiveClassRepository>().createLiveClass(
        batchId: _selectedBatch!.id,
        batchName: _selectedBatch!.name,
        teacherId: user.uid,
        teacherName: user.name,
        title: _title.text.trim(),
        meetingUrl: _meetingUrl.text.trim(),
        scheduledAt: _scheduledAt!,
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
      appBar: AppBar(title: const Text('Schedule Live Class')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader(label: 'Live class'),
              AppTextField(
                label: 'Title',
                controller: _title,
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
              const SizedBox(height: 12),
              AppTextField(
                label: 'Meeting link (Google Meet, Zoom, etc.)',
                controller: _meetingUrl,
                keyboardType: TextInputType.url,
                validator: Validators.url,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _pickSchedule,
                icon: const Icon(Icons.event_outlined),
                label: Text(
                  _scheduledAt == null
                      ? 'Set date & time'
                      : DateFormat('MMM d, yyyy h:mm a').format(_scheduledAt!),
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Schedule',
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
