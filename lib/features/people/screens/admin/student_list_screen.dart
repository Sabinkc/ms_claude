import 'package:flutter/material.dart';

import '../../../../core/constants/app_roles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../models/student_profile.dart';
import '../../repository/people_repository.dart';
import 'student_form_screen.dart';

class StudentListScreen extends StatelessWidget {
  const StudentListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = sl<PeopleRepository>();

    return Scaffold(
      appBar: AppBar(title: const Text('Students')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const StudentFormScreen()),
        ),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<StudentProfile>>(
        stream: repository.streamStudents(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(message: 'Could not load students: ${snapshot.error}');
          }
          if (!snapshot.hasData) {
            return const LoadingIndicator();
          }
          final students = snapshot.data!;
          if (students.isEmpty) {
            return const EmptyState(
              icon: Icons.school_outlined,
              message: 'No students yet. Tap + to add one.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: students.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final student = students[index];
              final isActive = student.status == AppUserStatus.active;
              return ListTile(
                leading: CircleAvatar(child: Text(student.name.isNotEmpty ? student.name[0].toUpperCase() : '?')),
                title: Text(student.name),
                subtitle: Text('${student.studentCode} • ${student.email}'),
                trailing: PopupMenuButton<String>(
                  onSelected: (action) => _handleAction(context, repository, student, action),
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
                  MaterialPageRoute(builder: (_) => StudentFormScreen(existing: student)),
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
    StudentProfile student,
    String action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      switch (action) {
        case 'toggle':
          final activating = student.status != AppUserStatus.active;
          await repository.setStudentActive(student.uid, activating);
          messenger.showSnackBar(
            SnackBar(content: Text(activating ? 'Student activated' : 'Student deactivated')),
          );
        case 'reset':
          await repository.sendPasswordResetEmail(student.email);
          messenger.showSnackBar(const SnackBar(content: Text('Password reset email sent')));
        case 'edit':
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => StudentFormScreen(existing: student)),
          );
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }
}
