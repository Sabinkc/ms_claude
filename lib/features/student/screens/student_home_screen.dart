import 'package:flutter/material.dart';

import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/role_scaffold.dart';

/// Placeholder for Day 2/3 (batch details, attendance, assignments, materials,
/// fees, notices - see the 3-day MVP plan). Wired up now so login -> role
/// redirect is testable end to end.
class StudentHomeScreen extends StatelessWidget {
  const StudentHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const RoleScaffold(
      title: 'Student',
      body: EmptyState(
        icon: Icons.construction_outlined,
        message: 'Student features are coming in Day 2/3 of the build.',
      ),
    );
  }
}
