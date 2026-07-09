import 'package:flutter/material.dart';

import '../../../core/widgets/role_scaffold.dart';
import '../../assignments/screens/teacher/teacher_assignments_screen.dart';
import '../../batches/screens/teacher/my_batches_screen.dart';
import '../../materials/screens/teacher/teacher_materials_screen.dart';
import '../../notices/screens/teacher_notices_screen.dart';

class TeacherHomeScreen extends StatelessWidget {
  const TeacherHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return RoleScaffold(
      title: 'Teacher',
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 1.1,
        children: [
          _HomeTile(
            icon: Icons.groups_outlined,
            label: 'My Batches',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MyBatchesScreen()),
            ),
          ),
          _HomeTile(
            icon: Icons.campaign_outlined,
            label: 'Notices',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TeacherNoticesScreen()),
            ),
          ),
          _HomeTile(
            icon: Icons.folder_open_outlined,
            label: 'Materials',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TeacherMaterialsScreen()),
            ),
          ),
          _HomeTile(
            icon: Icons.assignment_outlined,
            label: 'Assignments',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TeacherAssignmentsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeTile extends StatelessWidget {
  const _HomeTile({required this.icon, required this.label, required this.onTap});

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
