import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../batches/models/batch.dart';
import '../../../batches/repository/batch_repository.dart';
import '../../repository/material_repository.dart';

class MaterialUploadScreen extends StatefulWidget {
  const MaterialUploadScreen({super.key});

  @override
  State<MaterialUploadScreen> createState() => _MaterialUploadScreenState();
}

class _MaterialUploadScreenState extends State<MaterialUploadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  Batch? _selectedBatch;
  File? _pickedFile;
  String? _pickedFileType;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'jpg', 'jpeg', 'png'],
    );
    if (result == null || result.files.single.path == null) return;
    setState(() {
      _pickedFile = File(result.files.single.path!);
      _pickedFileType = result.files.single.extension ?? 'file';
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedBatch == null || _pickedFile == null) {
      setState(() => _errorMessage = 'Pick a batch and a file.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final teacherId = context.read<AuthProvider>().appUser!.uid;
    try {
      final fileUrl = await sl<CloudinaryService>().uploadFile(_pickedFile!);
      await sl<MaterialRepository>().createMaterial(
        batchId: _selectedBatch!.id,
        batchName: _selectedBatch!.name,
        teacherId: teacherId,
        title: _title.text.trim(),
        fileUrl: fileUrl,
        fileType: _pickedFileType ?? 'file',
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
      appBar: AppBar(title: const Text('Upload Material')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Title',
                controller: _title,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              StreamBuilder<List<Batch>>(
                stream: sl<BatchRepository>().streamBatchesForTeacher(teacherId),
                builder: (context, snapshot) {
                  final batches = snapshot.data ?? const <Batch>[];
                  return DropdownButtonFormField<Batch>(
                    initialValue: _selectedBatch,
                    decoration: const InputDecoration(labelText: 'Batch', border: OutlineInputBorder()),
                    items: batches
                        .map((b) => DropdownMenuItem(value: b, child: Text(b.name)))
                        .toList(),
                    onChanged: (value) => setState(() => _selectedBatch = value),
                  );
                },
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _pickFile,
                icon: const Icon(Icons.attach_file),
                label: Text(_pickedFile == null ? 'Choose file' : _pickedFile!.path.split('/').last),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Upload',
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
