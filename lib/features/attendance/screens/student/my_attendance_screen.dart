import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../models/attendance_record.dart';
import '../../repository/attendance_repository.dart';

/// Flags below this percentage - see project design doc for the "low
/// attendance" threshold decision.
const double _lowAttendanceThreshold = 0.75;

class MyAttendanceScreen extends StatefulWidget {
  const MyAttendanceScreen({super.key});

  @override
  State<MyAttendanceScreen> createState() => _MyAttendanceScreenState();
}

class _MyAttendanceScreenState extends State<MyAttendanceScreen> {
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
      appBar: AppBar(title: const Text('My Attendance')),
      body: StreamBuilder<List<AttendanceRecord>>(
        stream: sl<AttendanceRepository>().streamForStudent(studentId),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(
              message: 'Could not load attendance: ${snapshot.error}',
              onRetry: () => setState(() {}),
            );
          }
          if (!snapshot.hasData) {
            return const LoadingIndicator();
          }
          final allRecords = snapshot.data!;
          if (allRecords.isEmpty) {
            return const EmptyState(message: 'No attendance recorded yet.');
          }

          final present = allRecords
              .where((r) => r.status == AttendanceStatus.present || r.status == AttendanceStatus.late)
              .length;
          final percentage = present / allRecords.length;
          final isLow = percentage < _lowAttendanceThreshold;

          final records = _query.isEmpty
              ? allRecords
              : allRecords
                  .where((r) => DateFormat('MMM d, yyyy')
                      .format(r.date)
                      .toLowerCase()
                      .contains(_query.toLowerCase()))
                  .toList();

          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(16),
                color: isLow
                    ? Theme.of(context).colorScheme.errorContainer
                    : Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Overall attendance', style: Theme.of(context).textTheme.bodyMedium),
                          Text(
                            '${(percentage * 100).toStringAsFixed(1)}%',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                        ],
                      ),
                      if (isLow)
                        Icon(Icons.warning_amber, color: Theme.of(context).colorScheme.error),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SearchField(
                  controller: _searchController,
                  hintText: 'Search by date',
                  onChanged: (value) => setState(() => _query = value),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: records.isEmpty
                    ? const EmptyState(icon: Icons.search_off, message: 'No records match your search.')
                    : RefreshIndicator(
                        onRefresh: () async => setState(() {}),
                        child: ListView.separated(
                          itemCount: records.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final record = records[index];
                            return ListTile(
                              title: Text(DateFormat('MMM d, yyyy').format(record.date)),
                              trailing: Text(AttendanceStatus.label(record.status)),
                            );
                          },
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
