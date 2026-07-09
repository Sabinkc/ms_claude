import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../people/models/student_profile.dart';
import '../../../people/repository/people_repository.dart';
import '../../models/batch.dart';
import '../../repository/batch_repository.dart';

class StudentMyBatchesScreen extends StatelessWidget {
  const StudentMyBatchesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final studentId = context.read<AuthProvider>().appUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('My Batches')),
      body: StreamBuilder<StudentProfile?>(
        stream: sl<PeopleRepository>().streamStudent(studentId),
        builder: (context, studentSnapshot) {
          if (studentSnapshot.hasError) {
            return ErrorView(message: 'Could not load profile: ${studentSnapshot.error}');
          }
          if (!studentSnapshot.hasData) {
            return const LoadingIndicator();
          }
          final batchIds = studentSnapshot.data?.batchIds ?? const <String>[];
          if (batchIds.isEmpty) {
            return const EmptyState(
              icon: Icons.groups_outlined,
              message: 'You are not assigned to any batch yet. Contact your admin.',
            );
          }

          final batchRepository = sl<BatchRepository>();
          return FutureBuilder<List<Batch?>>(
            future: Future.wait(batchIds.map(batchRepository.getBatch)),
            builder: (context, batchSnapshot) {
              if (batchSnapshot.hasError) {
                return ErrorView(message: 'Could not load batches: ${batchSnapshot.error}');
              }
              if (!batchSnapshot.hasData) {
                return const LoadingIndicator();
              }
              final batches = batchSnapshot.data!.whereType<Batch>().toList();
              if (batches.isEmpty) {
                return const EmptyState(message: 'Your batch assignment could not be found.');
              }
              return ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: batches.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final batch = batches[index];
                  return ListTile(
                    title: Text(batch.name),
                    subtitle: Text(
                      '${batch.courseName}\n${batch.teacherName} • ${batch.scheduleSummary}\n${batch.room}',
                    ),
                    isThreeLine: true,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
