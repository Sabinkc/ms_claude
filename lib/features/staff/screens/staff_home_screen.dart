import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/home_greeting.dart';
import '../../../core/widgets/nav_tile.dart';
import '../../../core/widgets/role_scaffold.dart';
import '../../auth/providers/auth_provider.dart';
import '../../profile/screens/profile_screen.dart';
import '../../salary/screens/my_salary_screen.dart';

/// Staff has minimal feature-specific screens - this account type exists so
/// admin can track non-teaching staff and pay them, per project memory
/// "post-mvp-feature-roadmap" (Staff Management Phase 2, Salary Phase 3).
class StaffHomeScreen extends StatelessWidget {
  const StaffHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AuthProvider>().appUser?.name ?? '';

    return RoleScaffold(
      title: 'Staff',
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
          HomeGreeting(name: name, subtitle: 'Welcome to the staff portal'),
          Expanded(
            child: GridView.count(
              padding: const EdgeInsets.all(16),
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1.1,
              children: [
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
