import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../batches/models/batch.dart';
import '../../../batches/repository/batch_repository.dart';
import '../material_browse_screen.dart';
import 'material_upload_screen.dart';

class TeacherMaterialsScreen extends StatelessWidget {
  const TeacherMaterialsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final teacherId = context.read<AuthProvider>().appUser!.uid;
    return StreamBuilder<List<Batch>>(
      stream: sl<BatchRepository>().streamBatchesForTeacher(teacherId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const LoadingIndicator();
        final batchIds = snapshot.data!.map((b) => b.id).toList();
        return MaterialBrowseScreen(
          batchIds: batchIds,
          canUpload: true,
          onUpload: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const MaterialUploadScreen()),
          ),
        );
      },
    );
  }
}
