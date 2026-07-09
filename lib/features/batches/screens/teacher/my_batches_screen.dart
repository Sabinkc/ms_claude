import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/role_scaffold.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../models/batch.dart';
import '../../repository/batch_repository.dart';
import 'teacher_batch_detail_screen.dart';

class MyBatchesScreen extends StatelessWidget {
  const MyBatchesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final teacherId = context.read<AuthProvider>().appUser!.uid;
    final repository = sl<BatchRepository>();

    return RoleScaffold(
      title: 'My Batches',
      body: StreamBuilder<List<Batch>>(
        stream: repository.streamBatchesForTeacher(teacherId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(message: 'Could not load batches: ${snapshot.error}');
          }
          if (!snapshot.hasData) {
            return const LoadingIndicator();
          }
          final batches = snapshot.data!;
          if (batches.isEmpty) {
            return const EmptyState(
              icon: Icons.groups_outlined,
              message: 'No batches assigned to you yet.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: batches.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final batch = batches[index];
              return ListTile(
                title: Text(batch.name),
                subtitle: Text('${batch.courseName}\n${batch.scheduleSummary} • ${batch.room}'),
                isThreeLine: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => TeacherBatchDetailScreen(batch: batch)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
