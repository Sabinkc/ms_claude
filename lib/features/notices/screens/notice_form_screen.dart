import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/providers/auth_provider.dart';
import '../../batches/models/batch.dart';
import '../../batches/repository/batch_repository.dart';
import '../models/notice.dart';
import '../repository/notice_repository.dart';

class NoticeFormScreen extends StatefulWidget {
  const NoticeFormScreen({super.key});

  @override
  State<NoticeFormScreen> createState() => _NoticeFormScreenState();
}

class _NoticeFormScreenState extends State<NoticeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  String _audience = NoticeAudience.all;
  Batch? _selectedBatch;
  String? _selectedBatchId;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_audience == NoticeAudience.batch && _selectedBatch == null) {
      setState(() => _errorMessage = 'Select a batch.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final user = context.read<AuthProvider>().appUser!;
    try {
      await sl<NoticeRepository>().createNotice(
        title: _title.text.trim(),
        body: _body.text.trim(),
        audience: _audience,
        targetId: _audience == NoticeAudience.batch ? _selectedBatch!.id : null,
        targetName: _audience == NoticeAudience.batch ? _selectedBatch!.name : null,
        createdBy: user.uid,
        createdByName: user.name,
        createdByRole: user.role,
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
    final user = context.watch<AuthProvider>().appUser!;
    final batchStream = user.isAdmin
        ? sl<BatchRepository>().streamBatches()
        : sl<BatchRepository>().streamBatchesForTeacher(user.uid);

    return Scaffold(
      appBar: AppBar(title: const Text('Publish Notice')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader(label: 'Notice'),
              AppTextField(
                label: 'Title',
                controller: _title,
                validator: Validators.required,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Message',
                controller: _body,
                validator: Validators.required,
              ),
              const SizedBox(height: 28),
              const SectionHeader(label: 'Audience'),
              DropdownButtonFormField<String>(
                initialValue: _audience,
                decoration: const InputDecoration(labelText: 'Audience', border: OutlineInputBorder()),
                items: [
                  if (user.isAdmin)
                    const DropdownMenuItem(value: NoticeAudience.all, child: Text('Everyone')),
                  const DropdownMenuItem(value: NoticeAudience.batch, child: Text('Specific batch')),
                ],
                onChanged: (value) => setState(() {
                  _audience = value ?? _audience;
                  _selectedBatch = null;
                  _selectedBatchId = null;
                }),
              ),
              if (_audience == NoticeAudience.batch) ...[
                const SizedBox(height: 12),
                StreamBuilder<List<Batch>>(
                  stream: batchStream,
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
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Publish',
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
