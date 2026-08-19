import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/home_greeting.dart';
import '../../../core/widgets/nav_tile.dart';
import '../../../core/widgets/role_scaffold.dart';
import '../../assignments/screens/teacher/teacher_assignments_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../../batches/screens/teacher/my_batches_screen.dart';
import '../../class_updates/screens/teacher/teacher_class_updates_screen.dart';
import '../../live_classes/screens/teacher/teacher_live_classes_screen.dart';
import '../../materials/screens/teacher/teacher_materials_screen.dart';
import '../../notices/screens/teacher_notices_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../../salary/screens/my_salary_screen.dart';

class TeacherHomeScreen extends StatelessWidget {
  const TeacherHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AuthProvider>().appUser?.name ?? '';

    return RoleScaffold(
      title: 'Teacher',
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
          HomeGreeting(name: name, subtitle: 'Here\'s your teaching dashboard'),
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
                    MaterialPageRoute(builder: (_) => const MyBatchesScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.campaign_outlined,
                  label: 'Notices',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TeacherNoticesScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.folder_open_outlined,
                  label: 'Materials',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TeacherMaterialsScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.assignment_outlined,
                  label: 'Assignments',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TeacherAssignmentsScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.videocam_outlined,
                  label: 'Live Classes',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TeacherLiveClassesScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.today_outlined,
                  label: 'Class Updates',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TeacherClassUpdatesScreen()),
                  ),
                ),
                NavTile(
                  icon: Icons.payments_outlined,
                  label: 'My Salary',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MySalaryScreen()),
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
