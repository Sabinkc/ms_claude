import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_view.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../models/notice.dart';
import '../repository/notice_repository.dart';
import 'notice_form_screen.dart';

/// Shared across all three roles. [relevantBatchIds] scopes which
/// batch-audience notices show up: a student's enrolled batches, or a
/// teacher's assigned batches. Admin passes null to see everything
/// unfiltered. [canPublish] controls whether the compose FAB shows.
class NoticeFeedScreen extends StatelessWidget {
  const NoticeFeedScreen({
    super.key,
    required this.relevantBatchIds,
    required this.canPublish,
  });

  final List<String>? relevantBatchIds;
  final bool canPublish;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notices')),
      floatingActionButton: canPublish
          ? FloatingActionButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NoticeFormScreen()),
              ),
              child: const Icon(Icons.add),
            )
          : null,
      body: StreamBuilder<List<Notice>>(
        stream: sl<NoticeRepository>().streamAll(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(message: 'Could not load notices: ${snapshot.error}');
          }
          if (!snapshot.hasData) {
            return const LoadingIndicator();
          }
          final notices = relevantBatchIds == null
              ? snapshot.data!
              : snapshot.data!
                  .where((n) => n.isVisibleForBatches(relevantBatchIds!))
                  .toList();
          if (notices.isEmpty) {
            return const EmptyState(
              icon: Icons.campaign_outlined,
              message: 'No notices yet.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notices.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final notice = notices[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(notice.title, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(notice.body),
                      const SizedBox(height: 8),
                      Text(
                        '${notice.createdByName} • ${DateFormat('MMM d, yyyy').format(notice.createdAt)}'
                        '${notice.audience == NoticeAudience.batch ? ' • ${notice.targetName}' : ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
