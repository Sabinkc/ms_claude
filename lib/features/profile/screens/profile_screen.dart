import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_roles.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/services/cloudinary_service.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/status_chip.dart';
import '../../auth/providers/auth_provider.dart';
import '../repository/profile_repository.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  bool _isSavingInfo = false;
  bool _isUploadingPhoto = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().appUser!;
    _name = TextEditingController(text: user.name);
    _phone = TextEditingController(text: user.phone);
    _email = TextEditingController(text: user.email);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _saveInfo() async {
    if (!_formKey.currentState!.validate()) return;
    final user = context.read<AuthProvider>().appUser!;

    setState(() {
      _isSavingInfo = true;
      _errorMessage = null;
    });

    try {
      await sl<ProfileRepository>().updateBasicInfo(
        uid: user.uid,
        role: user.role,
        name: _name.text.trim(),
        phone: _phone.text.trim(),
      );
      if (mounted) await context.read<AuthProvider>().refreshAppUser();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Profile updated.')));
      }
    } catch (e) {
      setState(() => _errorMessage = '$e');
    } finally {
      if (mounted) setState(() => _isSavingInfo = false);
    }
  }

  Future<void> _changePhoto() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png'],
    );
    if (result == null || result.files.single.path == null) return;
    if (!mounted) return;
    final user = context.read<AuthProvider>().appUser!;

    setState(() {
      _isUploadingPhoto = true;
      _errorMessage = null;
    });

    try {
      final file = File(result.files.single.path!);
      final photoUrl = await sl<CloudinaryService>().uploadFile(file);
      await sl<ProfileRepository>().updatePhoto(
        uid: user.uid,
        role: user.role,
        photoUrl: photoUrl,
      );
      if (mounted) await context.read<AuthProvider>().refreshAppUser();
    } catch (e) {
      setState(() => _errorMessage = '$e');
    } finally {
      if (mounted) setState(() => _isUploadingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().appUser!;

    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundImage:
                          user.photoUrl != null ? NetworkImage(user.photoUrl!) : null,
                      child: user.photoUrl == null
                          ? const Icon(Icons.person, size: 48)
                          : null,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Material(
                        color: Theme.of(context).colorScheme.primary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _isUploadingPhoto ? null : _changePhoto,
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: _isUploadingPhoto
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Column(
                  children: [
                    Text(user.name, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 6),
                    StatusChip(label: _roleLabel(user.role), tone: StatusTone.positive),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              const SectionHeader(label: 'Contact details'),
              AppTextField(
                label: 'Name',
                controller: _name,
                validator: Validators.required,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: 'Phone',
                controller: _phone,
                keyboardType: TextInputType.phone,
                validator: Validators.phone,
              ),
              const SizedBox(height: 28),
              const SectionHeader(label: 'Account'),
              AppTextField(label: 'Email', controller: _email, enabled: false),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Save changes',
                isLoading: _isSavingInfo,
                onPressed: _saveInfo,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _roleLabel(String role) {
    switch (role) {
      case AppRoles.admin:
        return 'Admin';
      case AppRoles.teacher:
        return 'Teacher';
      case AppRoles.student:
        return 'Student';
      default:
        return role;
    }
  }
}
