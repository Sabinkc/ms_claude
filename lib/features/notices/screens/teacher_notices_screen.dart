import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../auth/providers/auth_provider.dart';
import '../../batches/models/batch.dart';
import '../../batches/repository/batch_repository.dart';
import 'notice_feed_screen.dart';

/// Resolves the teacher's assigned batch ids before rendering the shared
/// feed, so batch-scoped notices for their batches show up alongside
/// institute-wide ones.
class TeacherNoticesScreen extends StatelessWidget {
  const TeacherNoticesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final teacherId = context.read<AuthProvider>().appUser!.uid;
    return StreamBuilder<List<Batch>>(
      stream: sl<BatchRepository>().streamBatchesForTeacher(teacherId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const LoadingIndicator();
        final batchIds = snapshot.data!.map((b) => b.id).toList();
        return NoticeFeedScreen(relevantBatchIds: batchIds, canPublish: true);
      },
    );
  }
}
