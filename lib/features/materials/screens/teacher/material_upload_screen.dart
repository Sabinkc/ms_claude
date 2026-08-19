import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/services/cloudinary_service.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../batches/models/batch.dart';
import '../../../batches/repository/batch_repository.dart';
import '../../repository/material_repository.dart';

enum _SourceMode { file, link }

const _linkTypes = [
  ('link', 'Notes / document link'),
  ('video', 'Recorded video link'),
];

class MaterialUploadScreen extends StatefulWidget {
  const MaterialUploadScreen({super.key});

  @override
  State<MaterialUploadScreen> createState() => _MaterialUploadScreenState();
}

class _MaterialUploadScreenState extends State<MaterialUploadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _link = TextEditingController();
  Batch? _selectedBatch;
  String? _selectedBatchId;
  File? _pickedFile;
  String? _pickedFileType;
  _SourceMode _sourceMode = _SourceMode.file;
  String _linkType = 'link';
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _title.dispose();
    _link.dispose();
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
    if (_selectedBatch == null) {
      setState(() => _errorMessage = 'Pick a batch.');
      return;
    }
    if (_sourceMode == _SourceMode.file && _pickedFile == null) {
      setState(() => _errorMessage = 'Choose a file to upload.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final teacherId = context.read<AuthProvider>().appUser!.uid;
    try {
      final String fileUrl;
      final String fileType;
      if (_sourceMode == _SourceMode.link) {
        fileUrl = _link.text.trim();
        fileType = _linkType;
      } else {
        fileUrl = await sl<CloudinaryService>().uploadFile(_pickedFile!);
        fileType = _pickedFileType ?? 'file';
      }
      await sl<MaterialRepository>().createMaterial(
        batchId: _selectedBatch!.id,
        batchName: _selectedBatch!.name,
        teacherId: teacherId,
        title: _title.text.trim(),
        fileUrl: fileUrl,
        fileType: fileType,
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
              const SectionHeader(label: 'Material details'),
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
              const SizedBox(height: 20),
              SegmentedButton<_SourceMode>(
                segments: const [
                  ButtonSegment(value: _SourceMode.file, label: Text('Upload file'), icon: Icon(Icons.upload_file)),
                  ButtonSegment(value: _SourceMode.link, label: Text('Paste link'), icon: Icon(Icons.link)),
                ],
                selected: {_sourceMode},
                onSelectionChanged: (selection) => setState(() => _sourceMode = selection.first),
              ),
              const SizedBox(height: 16),
              if (_sourceMode == _SourceMode.file)
                OutlinedButton.icon(
                  onPressed: _pickFile,
                  icon: const Icon(Icons.attach_file),
                  label: Text(_pickedFile == null ? 'Choose file' : _pickedFile!.path.split('/').last),
                )
              else ...[
                DropdownButtonFormField<String>(
                  initialValue: _linkType,
                  decoration: const InputDecoration(labelText: 'Link type', border: OutlineInputBorder()),
                  items: _linkTypes
                      .map((t) => DropdownMenuItem(value: t.$1, child: Text(t.$2)))
                      .toList(),
                  onChanged: (value) => setState(() => _linkType = value ?? _linkType),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Link URL (YouTube, Google Drive, Zoom, etc.)',
                  controller: _link,
                  keyboardType: TextInputType.url,
                  validator: _sourceMode == _SourceMode.link ? Validators.url : null,
                ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: _sourceMode == _SourceMode.link ? 'Add link' : 'Upload',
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
