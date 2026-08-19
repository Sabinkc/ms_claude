import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../models/staff_profile.dart';
import '../../repository/people_repository.dart';

class StaffFormScreen extends StatefulWidget {
  const StaffFormScreen({super.key, this.existing});

  final StaffProfile? existing;

  @override
  State<StaffFormScreen> createState() => _StaffFormScreenState();
}

class _StaffFormScreenState extends State<StaffFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _password;
  late final TextEditingController _staffCode;
  late final TextEditingController _designation;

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
    _staffCode = TextEditingController(text: existing?.staffCode);
    _designation = TextEditingController(text: existing?.designation);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _password.dispose();
    _staffCode.dispose();
    _designation.dispose();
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
      final codeChanged =
          !_isEditing || _staffCode.text.trim() != widget.existing!.staffCode;
      if (codeChanged && await repository.staffCodeExists(_staffCode.text.trim())) {
        setState(() {
          _errorMessage = 'A staff member with this code already exists.';
          _isSubmitting = false;
        });
        return;
      }
      if (_isEditing) {
        await repository.updateStaffProfile(
          widget.existing!.uid,
          name: _name.text.trim(),
          phone: _phone.text.trim(),
          staffCode: _staffCode.text.trim(),
          designation: _designation.text.trim(),
        );
      } else {
        await repository.createStaff(
          name: _name.text.trim(),
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          password: _password.text,
          staffCode: _staffCode.text.trim(),
          designation: _designation.text.trim(),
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
      appBar: AppBar(title: Text(_isEditing ? 'Edit Staff' : 'Add Staff')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionHeader(label: 'Account'),
              AppTextField(label: 'Full name', controller: _name, validator: _required),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Email',
                controller: _email,
                enabled: !_isEditing,
                keyboardType: TextInputType.emailAddress,
                validator: Validators.email,
              ),
              if (!_isEditing) ...[
                const SizedBox(height: 12),
                AppTextField(
                  label: 'Initial password',
                  controller: _password,
                  obscureText: true,
                  validator: (v) => Validators.minLength(v, 6, label: 'Password'),
                ),
              ],
              const SizedBox(height: 12),
              AppTextField(label: 'Phone', controller: _phone, validator: Validators.phone),
              const SizedBox(height: 28),
              const SectionHeader(label: 'Staff details'),
              AppTextField(
                label: 'Staff code',
                controller: _staffCode,
                validator: _required,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Designation (e.g. Accountant, Receptionist)',
                controller: _designation,
                validator: _required,
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: _isEditing ? 'Save changes' : 'Create staff member',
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
