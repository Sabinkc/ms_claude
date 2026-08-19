import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../auth/providers/auth_provider.dart';
import '../../../batches/models/batch.dart';
import '../../../people/models/student_profile.dart';
import '../../../people/repository/people_repository.dart';
import '../../models/attendance_record.dart';
import '../../repository/attendance_repository.dart';

class MarkAttendanceScreen extends StatefulWidget {
  const MarkAttendanceScreen({super.key, required this.batch});

  final Batch batch;

  @override
  State<MarkAttendanceScreen> createState() => _MarkAttendanceScreenState();
}

class _MarkAttendanceScreenState extends State<MarkAttendanceScreen> {
  DateTime _date = DateTime.now();
  final Map<String, String> _statusByStudent = {};
  bool _isSubmitting = false;
  String? _errorMessage;
  bool _loadedExistingForDate = false;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      _date = picked;
      _loadedExistingForDate = false;
      _statusByStudent.clear();
    });
  }

  Future<void> _loadExistingSession() async {
    if (_loadedExistingForDate) return;
    _loadedExistingForDate = true;
    final existing = await sl<AttendanceRepository>().getSession(widget.batch.id, _date);
    if (!mounted) return;
    setState(() {
      for (final entry in existing.entries) {
        _statusByStudent[entry.key] = entry.value.status;
      }
    });
  }

  Future<void> _submit(List<StudentProfile> roster) async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final teacherId = context.read<AuthProvider>().appUser!.uid;
    final studentIdToName = {for (final s in roster) s.uid: s.name};
    final statusByStudent = {
      for (final s in roster) s.uid: _statusByStudent[s.uid] ?? AttendanceStatus.present,
    };

    try {
      await sl<AttendanceRepository>().markSession(
        batchId: widget.batch.id,
        courseId: widget.batch.courseId,
        date: _date,
        markedBy: teacherId,
        studentIdToName: studentIdToName,
        studentIdToStatus: statusByStudent,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Attendance saved')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      setState(() => _errorMessage = '$e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Attendance • ${widget.batch.name}'),
        actions: [
          TextButton.icon(
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_today, size: 18),
            label: Text(DateFormat('MMM d, yyyy').format(_date)),
          ),
        ],
      ),
      body: StreamBuilder<List<StudentProfile>>(
        stream: sl<PeopleRepository>().streamBatchRoster(widget.batch.id),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(
              message: 'Could not load roster: ${snapshot.error}',
              onRetry: () => setState(() {}),
            );
          }
          if (!snapshot.hasData) {
            return const LoadingIndicator();
          }
          final roster = snapshot.data!;
          if (roster.isEmpty) {
            return const EmptyState(message: 'No students assigned to this batch yet.');
          }

          _loadExistingSession();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${roster.length} students', style: Theme.of(context).textTheme.bodyMedium),
                    Text('P = Present  L = Late  A = Absent', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: roster.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final student = roster[index];
                    final status = _statusByStudent[student.uid] ?? AttendanceStatus.present;
                    return ListTile(
                      title: Text(student.name),
                      subtitle: Text(student.studentCode),
                      trailing: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: AttendanceStatus.present, label: Text('P')),
                          ButtonSegment(value: AttendanceStatus.late, label: Text('L')),
                          ButtonSegment(value: AttendanceStatus.absent, label: Text('A')),
                        ],
                        selected: {status},
                        onSelectionChanged: (selection) => setState(
                          () => _statusByStudent[student.uid] = selection.first,
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: PrimaryButton(
                  label: 'Save attendance',
                  isLoading: _isSubmitting,
                  onPressed: () => _submit(roster),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
