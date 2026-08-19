import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_roles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../people/models/staff_profile.dart';
import '../../../people/models/teacher_profile.dart';
import '../../../people/repository/people_repository.dart';
import '../../repository/salary_repository.dart';

class _Recipient {
  const _Recipient({required this.uid, required this.name, required this.role});
  final String uid;
  final String name;
  final String role;
}

class SalaryFormScreen extends StatefulWidget {
  const SalaryFormScreen({super.key});

  @override
  State<SalaryFormScreen> createState() => _SalaryFormScreenState();
}

class _SalaryFormScreenState extends State<SalaryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  _Recipient? _selectedRecipient;
  String? _selectedRecipientKey;
  DateTime _forMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _forMonth,
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime(DateTime.now().year + 1),
      initialDatePickerMode: DatePickerMode.year,
    );
    if (picked == null) return;
    setState(() => _forMonth = DateTime(picked.year, picked.month));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedRecipient == null) {
      setState(() => _errorMessage = 'Pick a teacher or staff member.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final adminId = context.read<AuthProvider>().appUser!.uid;
    try {
      await sl<SalaryRepository>().recordPayment(
        recipientId: _selectedRecipient!.uid,
        recipientName: _selectedRecipient!.name,
        recipientRole: _selectedRecipient!.role,
        amount: double.parse(_amount.text.trim()),
        forMonth: _forMonth,
        recordedBy: adminId,
        note: _note.text.trim().isEmpty ? null : _note.text.trim(),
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
      appBar: AppBar(title: const Text('Record Salary Payment')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader(label: 'Payment'),
              StreamBuilder<List<TeacherProfile>>(
                stream: sl<PeopleRepository>().streamTeachers(),
                builder: (context, teacherSnapshot) {
                  return StreamBuilder<List<StaffProfile>>(
                    stream: sl<PeopleRepository>().streamStaff(),
                    builder: (context, staffSnapshot) {
                      final recipients = [
                        ...(teacherSnapshot.data ?? const <TeacherProfile>[])
                            .map((t) => _Recipient(uid: t.uid, name: t.name, role: AppRoles.teacher)),
                        ...(staffSnapshot.data ?? const <StaffProfile>[])
                            .map((s) => _Recipient(uid: s.uid, name: s.name, role: AppRoles.staff)),
                      ];
                      final keys = recipients.map((r) => '${r.role}:${r.uid}').toSet();
                      final currentValue = keys.contains(_selectedRecipientKey) ? _selectedRecipientKey : null;
                      return DropdownButtonFormField<String>(
                        initialValue: currentValue,
                        decoration: const InputDecoration(
                          labelText: 'Recipient',
                          border: OutlineInputBorder(),
                        ),
                        items: recipients
                            .map((r) => DropdownMenuItem(
                                  value: '${r.role}:${r.uid}',
                                  child: Text('${r.name} (${r.role == AppRoles.teacher ? 'Teacher' : 'Staff'})'),
                                ))
                            .toList(),
                        onChanged: (key) {
                          setState(() {
                            _selectedRecipientKey = key;
                            _selectedRecipient =
                                key == null ? null : recipients.firstWhere((r) => '${r.role}:${r.uid}' == key);
                          });
                        },
                      );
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
              AppTextField(label: 'Note (optional)', controller: _note),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _pickMonth,
                icon: const Icon(Icons.event_outlined),
                label: Text('For ${DateFormat('MMMM yyyy').format(_forMonth)}'),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Record payment',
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
