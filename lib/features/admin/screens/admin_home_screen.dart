import 'package:flutter/material.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/widgets/role_scaffold.dart';
import '../../batches/models/batch.dart';
import '../../batches/repository/batch_repository.dart';
import '../../batches/screens/admin/batch_list_screen.dart';
import '../../courses/screens/admin/course_list_screen.dart';
import '../../fees/models/fee_invoice.dart';
import '../../fees/repository/fee_repository.dart';
import '../../fees/screens/admin/fee_list_screen.dart';
import '../../notices/screens/notice_feed_screen.dart';
import '../../people/models/student_profile.dart';
import '../../people/models/teacher_profile.dart';
import '../../people/repository/people_repository.dart';
import '../../people/screens/admin/student_list_screen.dart';
import '../../people/screens/admin/teacher_list_screen.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleScaffold(
      title: 'Admin Dashboard',
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: _DashboardCounts(),
          ),
          Expanded(
            child: GridView.count(
              padding: const EdgeInsets.all(16),
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1.1,
              children: [
                _AdminTile(
                  icon: Icons.school_outlined,
                  label: 'Students',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StudentListScreen()),
                  ),
                ),
                _AdminTile(
                  icon: Icons.person_outline,
                  label: 'Teachers',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TeacherListScreen()),
                  ),
                ),
                _AdminTile(
                  icon: Icons.menu_book_outlined,
                  label: 'Courses',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CourseListScreen()),
                  ),
                ),
                _AdminTile(
                  icon: Icons.groups_outlined,
                  label: 'Batches',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const BatchListScreen()),
                  ),
                ),
                _AdminTile(
                  icon: Icons.campaign_outlined,
                  label: 'Notices',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NoticeFeedScreen(relevantBatchIds: null, canPublish: true),
                    ),
                  ),
                ),
                _AdminTile(
                  icon: Icons.receipt_long_outlined,
                  label: 'Fees',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const FeeListScreen()),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Four client-computed summary cards - counts/sums derived from the same
/// streams the list screens already use, not a separate aggregation
/// mechanism (no Cloud Functions on this project's billing plan, see
/// project memory "backend-infra-decisions").
class _DashboardCounts extends StatelessWidget {
  const _DashboardCounts();

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 2.4,
      children: [
        StreamBuilder<List<StudentProfile>>(
          stream: sl<PeopleRepository>().streamStudents(),
          builder: (context, snapshot) => _CountCard(
            icon: Icons.school_outlined,
            label: 'Students',
            value: snapshot.data?.length.toString(),
          ),
        ),
        StreamBuilder<List<TeacherProfile>>(
          stream: sl<PeopleRepository>().streamTeachers(),
          builder: (context, snapshot) => _CountCard(
            icon: Icons.person_outline,
            label: 'Teachers',
            value: snapshot.data?.length.toString(),
          ),
        ),
        StreamBuilder<List<Batch>>(
          stream: sl<BatchRepository>().streamBatches(),
          builder: (context, snapshot) => _CountCard(
            icon: Icons.groups_outlined,
            label: 'Active Batches',
            value: snapshot.data?.where((b) => b.isActive).length.toString(),
          ),
        ),
        StreamBuilder<List<FeeInvoice>>(
          stream: sl<FeeRepository>().streamAll(),
          builder: (context, snapshot) {
            final due = snapshot.data
                ?.where((i) => !i.isPaid)
                .fold<double>(0, (sum, i) => sum + i.amount);
            return _CountCard(
              icon: Icons.receipt_long_outlined,
              label: 'Fees Due',
              value: due == null ? null : '₹${due.toStringAsFixed(0)}',
            );
          },
        ),
      ],
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({required this.icon, required this.label, this.value});

  final IconData icon;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value ?? '—',
                    style: Theme.of(context).textTheme.titleLarge,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminTile extends StatelessWidget {
  const _AdminTile({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(label, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}
