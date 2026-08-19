import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/di/injection_container.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../repository/class_update_repository.dart';
import '../class_update_form_screen.dart';
import '../class_update_list_screen.dart';

class TeacherClassUpdatesScreen extends StatelessWidget {
  const TeacherClassUpdatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final teacherId = context.read<AuthProvider>().appUser!.uid;
    return ClassUpdateListScreen(
      classUpdatesStreamBuilder: ({limit}) =>
          sl<ClassUpdateRepository>().streamForTeacher(teacherId, limit: limit),
      canCreate: true,
      onCreate: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const ClassUpdateFormScreen()),
      ),
    );
  }
}
