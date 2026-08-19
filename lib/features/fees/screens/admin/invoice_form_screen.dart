import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../people/models/student_profile.dart';
import '../../../people/repository/people_repository.dart';
import '../../repository/fee_repository.dart';

class InvoiceFormScreen extends StatefulWidget {
  const InvoiceFormScreen({super.key});

  @override
  State<InvoiceFormScreen> createState() => _InvoiceFormScreenState();
}

class _InvoiceFormScreenState extends State<InvoiceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _description = TextEditingController();
  StudentProfile? _selectedStudent;
  String? _selectedStudentId;
  DateTime? _dueDate;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _amount.dispose();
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

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedStudent == null || _dueDate == null) {
      setState(() => _errorMessage = 'Pick a student and a due date.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await sl<FeeRepository>().createInvoice(
        studentId: _selectedStudent!.uid,
        studentName: _selectedStudent!.name,
        amount: double.parse(_amount.text.trim()),
        description: _description.text.trim(),
        dueDate: _dueDate!,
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
    return Scaffold(
      appBar: AppBar(title: const Text('New Invoice')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader(label: 'Invoice'),
              StreamBuilder<List<StudentProfile>>(
                stream: sl<PeopleRepository>().streamStudents(),
                builder: (context, snapshot) {
                  final students = snapshot.data ?? const <StudentProfile>[];
                  final studentIds = students.map((s) => s.uid).toSet();
                  final currentValue = studentIds.contains(_selectedStudentId) ? _selectedStudentId : null;
                  return DropdownButtonFormField<String>(
                    initialValue: currentValue,
                    decoration: const InputDecoration(labelText: 'Student', border: OutlineInputBorder()),
                    items: students
                        .map((s) => DropdownMenuItem(value: s.uid, child: Text('${s.name} (${s.studentCode})')))
                        .toList(),
                    onChanged: (uid) {
                      setState(() {
                        _selectedStudentId = uid;
                        _selectedStudent = uid == null ? null : students.firstWhere((s) => s.uid == uid);
                      });
                    },
                  );
                },
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Amount',
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => Validators.positiveNumber(v, label: 'Amount'),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Description',
                controller: _description,
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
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
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Create invoice',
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
