import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/di/injection_container.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../repository/assignment_repository.dart';
import '../assignment_form_screen.dart';
import '../assignment_list_screen.dart';
import 'grade_submissions_screen.dart';

class TeacherAssignmentsScreen extends StatelessWidget {
  const TeacherAssignmentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final teacherId = context.read<AuthProvider>().appUser!.uid;
    return AssignmentListScreen(
      assignmentsStreamBuilder: ({limit}) =>
          sl<AssignmentRepository>().streamForTeacher(teacherId, limit: limit),
      canCreate: true,
      onCreate: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AssignmentFormScreen()),
      ),
      onTapAssignment: (assignment) => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => GradeSubmissionsScreen(assignment: assignment)),
      ),
    );
  }
}
