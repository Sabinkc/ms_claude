import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../models/batch.dart';
import '../../repository/batch_repository.dart';
import 'batch_form_screen.dart';
import 'batch_roster_screen.dart';

class BatchListScreen extends StatelessWidget {
  const BatchListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = sl<BatchRepository>();

    return Scaffold(
      appBar: AppBar(title: const Text('Batches')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const BatchFormScreen()),
        ),
        child: const Icon(Icons.add),
      ),
      body: StreamBuilder<List<Batch>>(
        stream: repository.streamBatches(),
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
              message: 'No batches yet. Tap + to add one.',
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
                subtitle: Text(
                  '${batch.courseName} • ${batch.teacherName}\n${batch.scheduleSummary} • ${batch.room}',
                ),
                isThreeLine: true,
                trailing: PopupMenuButton<String>(
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'roster', child: Text('Manage roster')),
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(
                      value: 'toggle',
                      child: Text(batch.isActive ? 'Deactivate' : 'Activate'),
                    ),
                  ],
                  onSelected: (action) {
                    switch (action) {
                      case 'roster':
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => BatchRosterScreen(batch: batch),
                          ),
                        );
                      case 'edit':
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => BatchFormScreen(existing: batch)),
                        );
                      case 'toggle':
                        repository.setBatchActive(batch.id, !batch.isActive);
                    }
                  },
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => BatchRosterScreen(batch: batch)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
