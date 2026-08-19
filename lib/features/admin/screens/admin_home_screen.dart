import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/widgets/home_greeting.dart';
import '../../../core/widgets/nav_tile.dart';
import '../../../core/widgets/role_scaffold.dart';
import '../../../core/widgets/section_header.dart';
import '../../attendance/screens/admin/admin_attendance_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../../batches/models/batch.dart';
import '../../batches/repository/batch_repository.dart';
import '../../batches/screens/admin/batch_list_screen.dart';
import '../../courses/screens/admin/course_list_screen.dart';
import '../../expenses/screens/admin/expense_list_screen.dart';
import '../../fees/models/fee_invoice.dart';
import '../../fees/repository/fee_repository.dart';
import '../../fees/screens/admin/fee_list_screen.dart';
import '../../notices/screens/notice_feed_screen.dart';
import '../../people/models/student_profile.dart';
import '../../people/models/teacher_profile.dart';
import '../../people/repository/people_repository.dart';
import '../../people/screens/admin/staff_list_screen.dart';
import '../../people/screens/admin/student_list_screen.dart';
import '../../people/screens/admin/teacher_list_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../../reports/screens/admin/reports_screen.dart';
import '../../salary/screens/admin/salary_list_screen.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AuthProvider>().appUser?.name ?? '';

    return RoleScaffold(
      title: 'Admin Dashboard',
      actions: [
        IconButton(
          icon: const Icon(Icons.account_circle_outlined),
          tooltip: 'My Profile',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ProfileScreen()),
          ),
        ),
      ],
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: HomeGreeting(name: name, subtitle: 'Here\'s what\'s happening at your institute'),
          ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: _DashboardCounts(),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
            sliver: const SliverToBoxAdapter(child: SectionHeader(label: 'Manage')),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            sliver: SliverGrid.count(
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1.1,
              children: [
                NavTile(
                  icon: Icons.school_outlined,
                  label: 'Students',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StudentListScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.person_outline,
                  label: 'Teachers',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TeacherListScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.badge_outlined,
                  label: 'Staff',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StaffListScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.menu_book_outlined,
                  label: 'Courses',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CourseListScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.groups_outlined,
                  label: 'Batches',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const BatchListScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.campaign_outlined,
                  label: 'Notices',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NoticeFeedScreen(relevantBatchIds: null, canPublish: true),
                    ),
                  ),
                ),
                NavTile(
                  icon: Icons.receipt_long_outlined,
                  label: 'Fees',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const FeeListScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.checklist,
                  label: 'Attendance',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AdminAttendanceScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.payments_outlined,
                  label: 'Salary',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SalaryListScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.receipt_outlined,
                  label: 'Expenses',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ExpenseListScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.bar_chart_outlined,
                  label: 'Reports',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ReportsScreen()),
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
            final unpaid = snapshot.data?.where((i) => !i.isPaid).toList();
            final due = unpaid?.fold<double>(0, (sum, i) => sum + i.amount);
            final overdueCount = unpaid?.where((i) => i.isOverdue).length ?? 0;
            return _CountCard(
              icon: Icons.receipt_long_outlined,
              label: 'Fees Due',
              value: due == null ? null : '₹${due.toStringAsFixed(0)}',
              alertText: overdueCount > 0 ? '$overdueCount overdue' : null,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const FeeListScreen()),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.icon,
    required this.label,
    this.value,
    this.alertText,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String? value;
  final String? alertText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: colorScheme.primaryContainer, shape: BoxShape.circle),
                child: Icon(icon, size: 20, color: colorScheme.onPrimaryContainer),
              ),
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
                    if (alertText != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        alertText!,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: colorScheme.error, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
