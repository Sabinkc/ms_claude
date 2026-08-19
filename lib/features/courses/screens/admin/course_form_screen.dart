import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../models/course.dart';
import '../../repository/course_repository.dart';

class CourseFormScreen extends StatefulWidget {
  const CourseFormScreen({super.key, this.existing});

  final Course? existing;

  @override
  State<CourseFormScreen> createState() => _CourseFormScreenState();
}

class _CourseFormScreenState extends State<CourseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _durationWeeks;
  late final TextEditingController _feeAmount;
  late String _feeType;

  bool _isSubmitting = false;
  String? _errorMessage;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _name = TextEditingController(text: existing?.name);
    _description = TextEditingController(text: existing?.description);
    _durationWeeks = TextEditingController(text: existing?.durationWeeks.toString());
    _feeAmount = TextEditingController(text: existing?.feeAmount.toString());
    _feeType = existing?.feeType ?? FeeType.oneTime;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _durationWeeks.dispose();
    _feeAmount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final repository = sl<CourseRepository>();
    try {
      final nameExists = await repository.courseNameExists(
        _name.text.trim(),
        excludingId: _isEditing ? widget.existing!.id : null,
      );
      if (nameExists) {
        setState(() {
          _errorMessage = 'A course with this name already exists.';
          _isSubmitting = false;
        });
        return;
      }
      if (_isEditing) {
        await repository.updateCourse(
          widget.existing!.id,
          name: _name.text.trim(),
          description: _description.text.trim(),
          durationWeeks: int.parse(_durationWeeks.text.trim()),
          feeAmount: double.parse(_feeAmount.text.trim()),
          feeType: _feeType,
        );
      } else {
        await repository.createCourse(
          name: _name.text.trim(),
          description: _description.text.trim(),
          durationWeeks: int.parse(_durationWeeks.text.trim()),
          feeAmount: double.parse(_feeAmount.text.trim()),
          feeType: _feeType,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() => _errorMessage = '$e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Course' : 'Add Course')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader(label: 'Details'),
              AppTextField(label: 'Course name', controller: _name, validator: _required),
              const SizedBox(height: 12),
              AppTextField(label: 'Description', controller: _description),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Duration (weeks)',
                controller: _durationWeeks,
                keyboardType: TextInputType.number,
                validator: (v) => Validators.positiveInt(v, label: 'Duration'),
              ),
              const SizedBox(height: 28),
              const SectionHeader(label: 'Pricing'),
              AppTextField(
                label: 'Fee amount',
                controller: _feeAmount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => Validators.positiveNumber(v, label: 'Fee amount'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _feeType,
                decoration: const InputDecoration(labelText: 'Fee type', border: OutlineInputBorder()),
                items: FeeType.all
                    .map((type) => DropdownMenuItem(value: type, child: Text(FeeType.label(type))))
                    .toList(),
                onChanged: (value) => setState(() => _feeType = value ?? _feeType),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: _isEditing ? 'Save changes' : 'Create course',
                isLoading: _isSubmitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _required(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Required' : null;
}
