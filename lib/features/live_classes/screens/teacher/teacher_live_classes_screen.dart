import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/di/injection_container.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../repository/live_class_repository.dart';
import '../live_class_form_screen.dart';
import '../live_class_list_screen.dart';

class TeacherLiveClassesScreen extends StatelessWidget {
  const TeacherLiveClassesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final teacherId = context.read<AuthProvider>().appUser!.uid;
    return LiveClassListScreen(
      liveClassesStreamBuilder: ({limit}) =>
          sl<LiveClassRepository>().streamForTeacher(teacherId, limit: limit),
      canCreate: true,
      onCreate: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const LiveClassFormScreen()),
      ),
    );
  }
}
