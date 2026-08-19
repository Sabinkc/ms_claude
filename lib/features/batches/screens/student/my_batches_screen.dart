import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../people/models/student_profile.dart';
import '../../../people/repository/people_repository.dart';
import '../../models/batch.dart';
import '../../repository/batch_repository.dart';

class StudentMyBatchesScreen extends StatefulWidget {
  const StudentMyBatchesScreen({super.key});

  @override
  State<StudentMyBatchesScreen> createState() => _StudentMyBatchesScreenState();
}

class _StudentMyBatchesScreenState extends State<StudentMyBatchesScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final studentId = context.read<AuthProvider>().appUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('My Batches')),
      body: StreamBuilder<StudentProfile?>(
        stream: sl<PeopleRepository>().streamStudent(studentId),
        builder: (context, studentSnapshot) {
          if (studentSnapshot.hasError) {
            return ErrorView(
              message: 'Could not load profile: ${studentSnapshot.error}',
              onRetry: () => setState(() {}),
            );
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
                return ErrorView(
                  message: 'Could not load batches: ${batchSnapshot.error}',
                  onRetry: () => setState(() {}),
                );
              }
              if (!batchSnapshot.hasData) {
                return const LoadingIndicator();
              }
              final allBatches = batchSnapshot.data!.whereType<Batch>().toList();
              if (allBatches.isEmpty) {
                return const EmptyState(message: 'Your batch assignment could not be found.');
              }
              final batches = _query.isEmpty
                  ? allBatches
                  : allBatches
                      .where((b) =>
                          b.name.toLowerCase().contains(_query.toLowerCase()) ||
                          b.courseName.toLowerCase().contains(_query.toLowerCase()))
                      .toList();
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: SearchField(
                      controller: _searchController,
                      hintText: 'Search batches',
                      onChanged: (value) => setState(() => _query = value),
                    ),
                  ),
                  Expanded(
                    child: batches.isEmpty
                        ? const EmptyState(icon: Icons.search_off, message: 'No batches match your search.')
                        : RefreshIndicator(
                            onRefresh: () async => setState(() {}),
                            child: ListView.separated(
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
                            ),
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
