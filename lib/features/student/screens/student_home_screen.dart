import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/home_greeting.dart';
import '../../../core/widgets/nav_tile.dart';
import '../../../core/widgets/role_scaffold.dart';
import '../../assignments/screens/student/student_assignments_screen.dart';
import '../../attendance/screens/student/my_attendance_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../../batches/screens/student/my_batches_screen.dart';
import '../../class_updates/screens/student/student_class_updates_screen.dart';
import '../../fees/screens/student/student_fees_screen.dart';
import '../../live_classes/screens/student/student_live_classes_screen.dart';
import '../../materials/screens/student/student_materials_screen.dart';
import '../../notices/screens/student_notices_screen.dart';
import '../../profile/screens/profile_screen.dart';

class StudentHomeScreen extends StatelessWidget {
  const StudentHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AuthProvider>().appUser?.name ?? '';

    return RoleScaffold(
      title: 'Student',
      actions: [
        IconButton(
          icon: const Icon(Icons.account_circle_outlined),
          tooltip: 'My Profile',
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ProfileScreen()),
          ),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeGreeting(name: name, subtitle: 'Here\'s your student dashboard'),
          Expanded(
            child: GridView.count(
              padding: const EdgeInsets.all(16),
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1.1,
              children: [
                NavTile(
                  icon: Icons.groups_outlined,
                  label: 'My Batches',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StudentMyBatchesScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.checklist,
                  label: 'Attendance',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MyAttendanceScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.campaign_outlined,
                  label: 'Notices',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StudentNoticesScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.folder_open_outlined,
                  label: 'Materials',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StudentMaterialsScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.assignment_outlined,
                  label: 'Assignments',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StudentAssignmentsScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.receipt_long_outlined,
                  label: 'Fees',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StudentFeesScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.videocam_outlined,
                  label: 'Live Classes',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StudentLiveClassesScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.today_outlined,
                  label: 'Class Updates',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const StudentClassUpdatesScreen()),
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
