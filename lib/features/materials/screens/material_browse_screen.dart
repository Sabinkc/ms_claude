import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/load_more_footer.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/sort_menu_button.dart';
import '../models/material.dart';
import '../repository/material_repository.dart';

/// Shared by student and teacher: [batchIds] scopes which batches' materials
/// show up. [canUpload] shows the compose FAB (teacher only).
class MaterialBrowseScreen extends StatefulWidget {
  const MaterialBrowseScreen({
    super.key,
    required this.batchIds,
    this.canUpload = false,
    this.onUpload,
  });

  final List<String> batchIds;
  final bool canUpload;
  final VoidCallback? onUpload;

  @override
  State<MaterialBrowseScreen> createState() => _MaterialBrowseScreenState();
}

class _MaterialBrowseScreenState extends State<MaterialBrowseScreen> {
  static const _sortOptions = [
    SortOption('newest', 'Newest first'),
    SortOption('oldest', 'Oldest first'),
    SortOption('title', 'Title (A-Z)'),
  ];

  static const _pageSize = 25;

  final _searchController = TextEditingController();
  String _query = '';
  String _sortBy = 'newest';
  int _limit = _pageSize;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CourseMaterial> _applyFilter(List<CourseMaterial> materials) {
    final filtered = _query.isEmpty
        ? [...materials]
        : materials.where((m) => m.title.toLowerCase().contains(_query.toLowerCase())).toList();
    filtered.sort((a, b) => switch (_sortBy) {
          'oldest' => a.uploadedAt.compareTo(b.uploadedAt),
          'title' => a.title.compareTo(b.title),
          _ => b.uploadedAt.compareTo(a.uploadedAt),
        });
    return filtered;
  }

  IconData _iconFor(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf_outlined;
      case 'doc':
      case 'docx':
        return Icons.description_outlined;
      case 'video':
        return Icons.smart_display_outlined;
      case 'link':
        return Icons.link;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Materials')),
      floatingActionButton: widget.canUpload
          ? FloatingActionButton(onPressed: widget.onUpload, child: const Icon(Icons.upload_file))
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: SearchField(
                    controller: _searchController,
                    hintText: 'Search materials',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                SortMenuButton(
                  options: _sortOptions,
                  selected: _sortBy,
                  onSelected: (value) => setState(() => _sortBy = value),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<CourseMaterial>>(
              stream: sl<MaterialRepository>().streamForBatches(widget.batchIds, limit: _limit),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load materials: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final allMaterials = snapshot.data!;
                final hasMore = allMaterials.length >= _limit;
                if (allMaterials.isEmpty) {
                  return EmptyState(
                    icon: Icons.folder_open_outlined,
                    message: 'No materials uploaded yet.',
                    actionLabel: widget.canUpload ? 'Upload material' : null,
                    onAction: widget.canUpload ? widget.onUpload : null,
                  );
                }
                final materials = _applyFilter(allMaterials);
                if (materials.isEmpty) {
                  return const EmptyState(icon: Icons.search_off, message: 'No materials match your search.');
                }
                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: materials.length + (hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      if (index == materials.length) {
                        return LoadMoreFooter(
                          onLoadMore: () => setState(() => _limit += _pageSize),
                        );
                      }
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
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
