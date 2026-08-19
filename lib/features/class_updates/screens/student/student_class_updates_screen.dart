import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../people/models/student_profile.dart';
import '../../../people/repository/people_repository.dart';
import '../../repository/class_update_repository.dart';
import '../class_update_list_screen.dart';

class StudentClassUpdatesScreen extends StatelessWidget {
  const StudentClassUpdatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final studentId = context.read<AuthProvider>().appUser!.uid;
    return StreamBuilder<StudentProfile?>(
      stream: sl<PeopleRepository>().streamStudent(studentId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const LoadingIndicator();
        final batchIds = snapshot.data?.batchIds ?? const <String>[];
        return ClassUpdateListScreen(
          classUpdatesStreamBuilder: ({limit}) =>
              sl<ClassUpdateRepository>().streamForBatches(batchIds, limit: limit),
        );
      },
    );
  }
}
