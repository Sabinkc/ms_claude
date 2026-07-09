import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../attendance/screens/teacher/attendance_history_screen.dart';
import '../../../attendance/screens/teacher/mark_attendance_screen.dart';
import '../../../people/models/student_profile.dart';
import '../../../people/repository/people_repository.dart';
import '../../models/batch.dart';

class TeacherBatchDetailScreen extends StatelessWidget {
  const TeacherBatchDetailScreen({super.key, required this.batch});

  final Batch batch;

  @override
  Widget build(BuildContext context) {
    final repository = sl<PeopleRepository>();

    return Scaffold(
      appBar: AppBar(title: Text(batch.name)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(batch.courseName, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text('${batch.scheduleSummary} • ${batch.room}'),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.checklist),
                    label: const Text('Mark Attendance'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => MarkAttendanceScreen(batch: batch)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.history),
                    label: const Text('History'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => AttendanceHistoryScreen(batch: batch)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Roster', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<StudentProfile>>(
              stream: repository.streamBatchRoster(batch.id),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(message: 'Could not load roster: ${snapshot.error}');
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final roster = snapshot.data!;
                if (roster.isEmpty) {
                  return const EmptyState(message: 'No students assigned to this batch yet.');
                }
                return ListView.separated(
                  itemCount: roster.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final student = roster[index];
                    return ListTile(
                      title: Text(student.name),
                      subtitle: Text(student.studentCode),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
