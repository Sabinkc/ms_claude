import 'package:flutter/material.dart';

import '../../../../core/constants/app_roles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../models/teacher_profile.dart';
import '../../repository/people_repository.dart';
import 'teacher_form_screen.dart';

class TeacherListScreen extends StatelessWidget {
  const TeacherListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = sl<PeopleRepository>();

    return Scaffold(
      appBar: AppBar(title: const Text('Teachers')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TeacherFormScreen()),
        ),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<TeacherProfile>>(
        stream: repository.streamTeachers(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(message: 'Could not load teachers: ${snapshot.error}');
          }
          if (!snapshot.hasData) {
            return const LoadingIndicator();
          }
          final teachers = snapshot.data!;
          if (teachers.isEmpty) {
            return const EmptyState(
              icon: Icons.person_outline,
              message: 'No teachers yet. Tap + to add one.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: teachers.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final teacher = teachers[index];
              final isActive = teacher.status == AppUserStatus.active;
              return ListTile(
                leading: CircleAvatar(child: Text(teacher.name.isNotEmpty ? teacher.name[0].toUpperCase() : '?')),
                title: Text(teacher.name),
                subtitle: Text('${teacher.employeeCode} • ${teacher.specialization}'),
                trailing: PopupMenuButton<String>(
                  onSelected: (action) => _handleAction(context, repository, teacher, action),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'toggle',
                      child: Text(isActive ? 'Deactivate' : 'Activate'),
                    ),
                    const PopupMenuItem(value: 'reset', child: Text('Send password reset email')),
                    const PopupMenuItem(value: 'edit', child: Text('Edit profile')),
                  ],
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => TeacherFormScreen(existing: teacher)),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    PeopleRepository repository,
    TeacherProfile teacher,
    String action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      switch (action) {
        case 'toggle':
          final activating = teacher.status != AppUserStatus.active;
          await repository.setTeacherActive(teacher.uid, activating);
          messenger.showSnackBar(
            SnackBar(content: Text(activating ? 'Teacher activated' : 'Teacher deactivated')),
          );
        case 'reset':
          await repository.sendPasswordResetEmail(teacher.email);
          messenger.showSnackBar(const SnackBar(content: Text('Password reset email sent')));
        case 'edit':
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => TeacherFormScreen(existing: teacher)),
          );
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }
}
