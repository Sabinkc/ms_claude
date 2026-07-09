import 'package:flutter/material.dart';

import '../../../core/widgets/role_scaffold.dart';
import '../../batches/screens/admin/batch_list_screen.dart';
import '../../courses/screens/admin/course_list_screen.dart';
import '../../notices/screens/notice_feed_screen.dart';
import '../../people/screens/admin/student_list_screen.dart';
import '../../people/screens/admin/teacher_list_screen.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleScaffold(
      title: 'Admin Dashboard',
      body: GridView.count(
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
        ],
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
