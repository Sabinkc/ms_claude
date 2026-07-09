import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../models/teacher_profile.dart';
import '../../repository/people_repository.dart';

class TeacherFormScreen extends StatefulWidget {
  const TeacherFormScreen({super.key, this.existing});

  final TeacherProfile? existing;

  @override
  State<TeacherFormScreen> createState() => _TeacherFormScreenState();
}

class _TeacherFormScreenState extends State<TeacherFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _password;
  late final TextEditingController _employeeCode;
  late final TextEditingController _qualification;
  late final TextEditingController _specialization;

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
    _employeeCode = TextEditingController(text: existing?.employeeCode);
    _qualification = TextEditingController(text: existing?.qualification);
    _specialization = TextEditingController(text: existing?.specialization);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _employeeCode.dispose();
    _qualification.dispose();
    _specialization.dispose();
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
        await repository.updateTeacherProfile(
          widget.existing!.uid,
          name: _name.text.trim(),
          phone: _phone.text.trim(),
          employeeCode: _employeeCode.text.trim(),
          qualification: _qualification.text.trim(),
          specialization: _specialization.text.trim(),
        );
      } else {
        await repository.createTeacher(
          name: _name.text.trim(),
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          password: _password.text,
          employeeCode: _employeeCode.text.trim(),
          qualification: _qualification.text.trim(),
          specialization: _specialization.text.trim(),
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
      appBar: AppBar(title: Text(_isEditing ? 'Edit Teacher' : 'Add Teacher')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(label: 'Full name', controller: _name, validator: _required),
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
                label: 'Employee code',
                controller: _employeeCode,
                validator: _required,
              ),
              const SizedBox(height: 12),
              AppTextField(label: 'Qualification', controller: _qualification),
              const SizedBox(height: 12),
              AppTextField(label: 'Specialization', controller: _specialization),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: _isEditing ? 'Save changes' : 'Create teacher',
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
