import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../batches/models/batch.dart';
import '../../models/attendance_record.dart';
import '../../repository/attendance_repository.dart';

class AttendanceHistoryScreen extends StatelessWidget {
  const AttendanceHistoryScreen({super.key, required this.batch});

  final Batch batch;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('History • ${batch.name}')),
      body: StreamBuilder<List<AttendanceRecord>>(
        stream: sl<AttendanceRepository>().streamForBatch(batch.id),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(message: 'Could not load attendance: ${snapshot.error}');
          }
          if (!snapshot.hasData) {
            return const LoadingIndicator();
          }
          final records = snapshot.data!;
          if (records.isEmpty) {
            return const EmptyState(message: 'No attendance marked yet for this batch.');
          }

          final byDay = <String, List<AttendanceRecord>>{};
          for (final record in records) {
            final key = DateFormat('MMM d, yyyy').format(record.date);
            byDay.putIfAbsent(key, () => []).add(record);
          }

          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: byDay.entries.map((entry) {
              final present = entry.value.where((r) => r.status == AttendanceStatus.present).length;
              return ExpansionTile(
                title: Text(entry.key),
                subtitle: Text('$present/${entry.value.length} present'),
                children: entry.value
                    .map((r) => ListTile(
                          title: Text(r.studentName),
                          trailing: Text(AttendanceStatus.label(r.status)),
                        ))
                    .toList(),
              );
            }).toList(),
          );
        },
      ),
    );
  }
}
