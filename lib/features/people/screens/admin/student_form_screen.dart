import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../models/student_profile.dart';
import '../../repository/people_repository.dart';

/// Handles both create (admin sets an initial password, the account is
/// created immediately - see project memory "backend-infra-decisions" for
/// why there's no invite-email flow here) and edit (contact/profile fields
/// only; email is immutable once set since it's tied to the Auth account).
class StudentFormScreen extends StatefulWidget {
  const StudentFormScreen({super.key, this.existing});

  final StudentProfile? existing;

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _password;
  late final TextEditingController _studentCode;
  late final TextEditingController _address;
  late final TextEditingController _guardianName;
  late final TextEditingController _guardianPhone;

  bool _isSubmitting = false;
  String? _errorMessage;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _name = TextEditingController(text: existing?.name);
    _email = TextEditingController(text: existing?.email);
    _phone = TextEditingController(text: existing?.phone);
    _password = TextEditingController();
    _studentCode = TextEditingController(text: existing?.studentCode);
    _address = TextEditingController(text: existing?.address);
    _guardianName = TextEditingController(text: existing?.guardianName);
    _guardianPhone = TextEditingController(text: existing?.guardianPhone);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _studentCode.dispose();
    _address.dispose();
    _guardianName.dispose();
    _guardianPhone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final repository = sl<PeopleRepository>();
    try {
      if (_isEditing) {
        await repository.updateStudentProfile(
          widget.existing!.uid,
          name: _name.text.trim(),
          phone: _phone.text.trim(),
          studentCode: _studentCode.text.trim(),
          address: _address.text.trim(),
          guardianName: _guardianName.text.trim(),
          guardianPhone: _guardianPhone.text.trim(),
        );
      } else {
        await repository.createStudent(
          name: _name.text.trim(),
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          password: _password.text,
          studentCode: _studentCode.text.trim(),
          address: _address.text.trim(),
          guardianName: _guardianName.text.trim(),
          guardianPhone: _guardianPhone.text.trim(),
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
      appBar: AppBar(title: Text(_isEditing ? 'Edit Student' : 'Add Student')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Full name',
                controller: _name,
                validator: _required,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Email',
                controller: _email,
                enabled: !_isEditing,
                keyboardType: TextInputType.emailAddress,
                validator: _required,
              ),
              if (!_isEditing) ...[
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Initial password',
                  controller: _password,
                  obscureText: true,
                  validator: (v) => (v == null || v.length < 6)
                      ? 'At least 6 characters'
                      : null,
                ),
              ],
              const SizedBox(height: 12),
              AppTextField(label: 'Phone', controller: _phone, validator: _required),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Student code / roll no.',
                controller: _studentCode,
                validator: _required,
              ),
              const SizedBox(height: 12),
              AppTextField(label: 'Address', controller: _address),
              const SizedBox(height: 12),
              AppTextField(label: 'Guardian name', controller: _guardianName),
              const SizedBox(height: 12),
              AppTextField(label: 'Guardian phone', controller: _guardianPhone),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: _isEditing ? 'Save changes' : 'Create student',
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
