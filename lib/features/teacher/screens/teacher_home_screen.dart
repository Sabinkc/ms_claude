import 'package:flutter/material.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/role_scaffold.dart';

/// Placeholder for Day 2/3 (attendance marking, assignments, materials,
/// notices - see the 3-day MVP plan). Wired up now so login -> role redirect
/// is testable end to end.
class TeacherHomeScreen extends StatelessWidget {
  const TeacherHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleScaffold(
      title: 'Teacher',
      body: EmptyState(
        icon: Icons.construction_outlined,
        message: 'Teacher features are coming in Day 2/3 of the build.',
      ),
    );
  }
}
