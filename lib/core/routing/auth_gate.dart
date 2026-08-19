import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/admin/screens/admin_home_screen.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/staff/screens/staff_home_screen.dart';
import '../../features/student/screens/student_home_screen.dart';
import '../../features/teacher/screens/teacher_home_screen.dart';
import '../widgets/loading_indicator.dart';

/// Root of the widget tree below MaterialApp: watches [AuthProvider] and
/// shows the right screen for whatever it reports - login, a role's home
/// screen, or a loading/error state. No named-route table; sub-screens
/// within a role just push via Navigator directly (see admin CRUD screens).
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    switch (auth.status) {
      case AuthStatus.loading:
        return const LoadingIndicator();
      case AuthStatus.unauthenticated:
        return const LoginScreen();
      case AuthStatus.error:
        return _MessageWithLogout(
          message: auth.errorMessage ?? 'Something went wrong.',
          onLogout: () => context.read<AuthProvider>().logout(),
        );
      case AuthStatus.authenticated:
        final user = auth.appUser;
        if (user == null) return const LoadingIndicator();
        if (!user.isActive) {
          return _MessageWithLogout(
            message: 'Your account is inactive. Contact your admin.',
            onLogout: () => context.read<AuthProvider>().logout(),
          );
        }
        if (user.isAdmin) return const AdminHomeScreen();
        if (user.isTeacher) return const TeacherHomeScreen();
        if (user.isStaff) return const StaffHomeScreen();
        return const StudentHomeScreen();
    }
  }
}

class _MessageWithLogout extends StatelessWidget {
  const _MessageWithLogout({required this.message, required this.onLogout});

  final String message;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onLogout, child: const Text('Log out')),
            ],
          ),
        ),
      ),
    );
  }
}
