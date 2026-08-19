import 'package:flutter/material.dart';

import '../../../../core/constants/app_roles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/load_more_footer.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../../core/widgets/sort_menu_button.dart';
import '../../../../core/widgets/status_chip.dart';
import '../../models/teacher_profile.dart';
import '../../repository/people_repository.dart';
import 'teacher_form_screen.dart';

enum _StatusFilter { all, active, inactive }

class TeacherListScreen extends StatefulWidget {
  const TeacherListScreen({super.key});

  @override
  State<TeacherListScreen> createState() => _TeacherListScreenState();
}

class _TeacherListScreenState extends State<TeacherListScreen> {
  static const _sortOptions = [
    SortOption('name', 'Name (A-Z)'),
    SortOption('code', 'Employee code'),
  ];

  static const _pageSize = 25;

  final _searchController = TextEditingController();
  String _query = '';
  _StatusFilter _statusFilter = _StatusFilter.all;
  String _sortBy = 'name';
  int _limit = _pageSize;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<TeacherProfile> _applyFilters(List<TeacherProfile> teachers) {
    final filtered = teachers.where((t) {
      final matchesStatus = switch (_statusFilter) {
        _StatusFilter.all => true,
        _StatusFilter.active => t.status == AppUserStatus.active,
        _StatusFilter.inactive => t.status != AppUserStatus.active,
      };
      if (!matchesStatus) return false;
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return t.name.toLowerCase().contains(q) ||
          t.employeeCode.toLowerCase().contains(q) ||
          t.email.toLowerCase().contains(q) ||
          t.specialization.toLowerCase().contains(q);
    }).toList();
    filtered.sort((a, b) => switch (_sortBy) {
          'code' => a.employeeCode.compareTo(b.employeeCode),
          _ => a.name.compareTo(b.name),
        });
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final repository = sl<PeopleRepository>();

    return Scaffold(
      appBar: AppBar(title: const Text('Teachers')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TeacherFormScreen()),
        ),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: SearchField(
                    controller: _searchController,
                    hintText: 'Search by name, code, or specialization',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                SortMenuButton(
                  options: _sortOptions,
                  selected: _sortBy,
                  onSelected: (value) => setState(() => _sortBy = value),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('All'),
                    selected: _statusFilter == _StatusFilter.all,
                    onSelected: (_) => setState(() => _statusFilter = _StatusFilter.all),
                  ),
                  ChoiceChip(
                    label: const Text('Active'),
                    selected: _statusFilter == _StatusFilter.active,
                    onSelected: (_) => setState(() => _statusFilter = _StatusFilter.active),
                  ),
                  ChoiceChip(
                    label: const Text('Inactive'),
                    selected: _statusFilter == _StatusFilter.inactive,
                    onSelected: (_) => setState(() => _statusFilter = _StatusFilter.inactive),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: StreamBuilder<List<TeacherProfile>>(
              stream: repository.streamTeachers(limit: _limit),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load teachers: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final allTeachers = snapshot.data!;
                final hasMore = allTeachers.length >= _limit;
                if (allTeachers.isEmpty) {
                  return EmptyState(
                    icon: Icons.person_outline,
                    message: 'No teachers yet.',
                    actionLabel: 'Add teacher',
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const TeacherFormScreen()),
                    ),
                  );
                }
                final teachers = _applyFilters(allTeachers);
                if (teachers.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off,
                    message: 'No teachers match your search.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: teachers.length + (hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      if (index == teachers.length) {
                        return LoadMoreFooter(
                          onLoadMore: () => setState(() => _limit += _pageSize),
                        );
                      }
                      final teacher = teachers[index];
                      final isActive = teacher.status == AppUserStatus.active;
                      return ListTile(
                        leading: CircleAvatar(
                          child: Text(teacher.name.isNotEmpty ? teacher.name[0].toUpperCase() : '?'),
                        ),
                        title: Text(teacher.name),
                        subtitle: Text('${teacher.employeeCode} • ${teacher.specialization}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StatusChip(
                              label: isActive ? 'Active' : 'Inactive',
                              tone: isActive ? StatusTone.positive : StatusTone.neutral,
                            ),
                            PopupMenuButton<String>(
                              onSelected: (action) => _handleAction(context, repository, teacher, action),
                              itemBuilder: (context) => [
                                PopupMenuItem(
                                  value: 'toggle',
                                  child: Text(isActive ? 'Deactivate' : 'Activate'),
                                ),
                                const PopupMenuItem(value: 'reset', child: Text('Send password reset email')),
                                const PopupMenuItem(value: 'edit', child: Text('Edit profile')),
                              ],
                            ),
                          ],
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => TeacherFormScreen(existing: teacher)),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    PeopleRepository repository,
    TeacherProfile teacher,
    String action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      switch (action) {
        case 'toggle':
          final isActive = teacher.status == AppUserStatus.active;
          if (isActive) {
            final confirmed = await confirmDialog(
              context,
              title: 'Deactivate teacher?',
              message:
                  '${teacher.name} will no longer be able to log in. You can reactivate them later.',
              confirmLabel: 'Deactivate',
              isDestructive: true,
            );
            if (!confirmed) return;
          }
          await repository.setTeacherActive(teacher.uid, !isActive);
          messenger.showSnackBar(
            SnackBar(content: Text(isActive ? 'Teacher deactivated' : 'Teacher activated')),
          );
        case 'reset':
          final confirmed = await confirmDialog(
            context,
            title: 'Send password reset email?',
            message: 'A password reset link will be emailed to ${teacher.email}.',
            confirmLabel: 'Send',
          );
          if (!confirmed) return;
          await repository.sendPasswordResetEmail(teacher.email);
          messenger.showSnackBar(const SnackBar(content: Text('Password reset email sent')));
        case 'edit':
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => TeacherFormScreen(existing: teacher)),
          );
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }
}
