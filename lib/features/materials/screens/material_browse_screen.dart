import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../models/material.dart';
import '../repository/material_repository.dart';

/// Shared by student and teacher: [batchIds] scopes which batches' materials
/// show up. [canUpload] shows the compose FAB (teacher only).
class MaterialBrowseScreen extends StatelessWidget {
  const MaterialBrowseScreen({
    super.key,
    required this.batchIds,
    this.canUpload = false,
    this.onUpload,
  });

  final List<String> batchIds;
  final bool canUpload;
  final VoidCallback? onUpload;

  IconData _iconFor(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'doc':
      case 'docx':
        return Icons.description_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Materials')),
      floatingActionButton: canUpload
          ? FloatingActionButton(onPressed: onUpload, child: const Icon(Icons.upload_file))
          : null,
      body: StreamBuilder<List<CourseMaterial>>(
        stream: sl<MaterialRepository>().streamForBatches(batchIds),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(message: 'Could not load materials: ${snapshot.error}');
          }
          if (!snapshot.hasData) {
            return const LoadingIndicator();
          }
          final materials = snapshot.data!;
          if (materials.isEmpty) {
            return const EmptyState(
              icon: Icons.folder_open_outlined,
              message: 'No materials uploaded yet.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: materials.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final material = materials[index];
              return ListTile(
                leading: Icon(_iconFor(material.fileType)),
                title: Text(material.title),
                subtitle: Text(
                  '${material.batchName} • ${DateFormat('MMM d, yyyy').format(material.uploadedAt)}',
                ),
                onTap: () async {
                  final uri = Uri.parse(material.fileUrl);
                  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
                  if (!launched && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Could not open file')),
                    );
                  }
                },
              );
            },
          );
        },
      ),
    );
  }
}
