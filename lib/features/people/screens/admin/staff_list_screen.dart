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
import '../../models/staff_profile.dart';
import '../../repository/people_repository.dart';
import 'staff_form_screen.dart';

enum _StatusFilter { all, active, inactive }

class StaffListScreen extends StatefulWidget {
  const StaffListScreen({super.key});

  @override
  State<StaffListScreen> createState() => _StaffListScreenState();
}

class _StaffListScreenState extends State<StaffListScreen> {
  static const _sortOptions = [
    SortOption('name', 'Name (A-Z)'),
    SortOption('code', 'Staff code'),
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

  List<StaffProfile> _applyFilters(List<StaffProfile> staff) {
    final filtered = staff.where((s) {
      final matchesStatus = switch (_statusFilter) {
        _StatusFilter.all => true,
        _StatusFilter.active => s.status == AppUserStatus.active,
        _StatusFilter.inactive => s.status != AppUserStatus.active,
      };
      if (!matchesStatus) return false;
      if (_query.isEmpty) return true;
      final q = _query.toLowerCase();
      return s.name.toLowerCase().contains(q) ||
          s.staffCode.toLowerCase().contains(q) ||
          s.designation.toLowerCase().contains(q);
    }).toList();
    filtered.sort((a, b) => switch (_sortBy) {
          'code' => a.staffCode.compareTo(b.staffCode),
          _ => a.name.compareTo(b.name),
        });
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final repository = sl<PeopleRepository>();

    return Scaffold(
      appBar: AppBar(title: const Text('Staff')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const StaffFormScreen()),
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
                    hintText: 'Search by name, code, or designation',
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
            child: StreamBuilder<List<StaffProfile>>(
              stream: repository.streamStaff(limit: _limit),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load staff: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final allStaff = snapshot.data!;
                final hasMore = allStaff.length >= _limit;
                if (allStaff.isEmpty) {
                  return EmptyState(
                    icon: Icons.badge_outlined,
                    message: 'No staff yet.',
                    actionLabel: 'Add staff',
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const StaffFormScreen()),
                    ),
                  );
                }
                final staff = _applyFilters(allStaff);
                if (staff.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off,
                    message: 'No staff match your search.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: staff.length + (hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      if (index == staff.length) {
                        return LoadMoreFooter(
                          onLoadMore: () => setState(() => _limit += _pageSize),
                        );
                      }
                      final member = staff[index];
                      final isActive = member.status == AppUserStatus.active;
                      return ListTile(
                        leading: CircleAvatar(
                          child: Text(member.name.isNotEmpty ? member.name[0].toUpperCase() : '?'),
                        ),
                        title: Text(member.name),
                        subtitle: Text('${member.staffCode} • ${member.designation}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StatusChip(
                              label: isActive ? 'Active' : 'Inactive',
                              tone: isActive ? StatusTone.positive : StatusTone.neutral,
                            ),
                            PopupMenuButton<String>(
                              onSelected: (action) => _handleAction(context, repository, member, action),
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
                          MaterialPageRoute(builder: (_) => StaffFormScreen(existing: member)),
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
    StaffProfile member,
    String action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      switch (action) {
        case 'toggle':
          final isActive = member.status == AppUserStatus.active;
          if (isActive) {
            final confirmed = await confirmDialog(
              context,
              title: 'Deactivate staff member?',
              message:
                  '${member.name} will no longer be able to log in. You can reactivate them later.',
              confirmLabel: 'Deactivate',
              isDestructive: true,
            );
            if (!confirmed) return;
          }
          await repository.setStaffActive(member.uid, !isActive);
          messenger.showSnackBar(
            SnackBar(content: Text(isActive ? 'Staff deactivated' : 'Staff activated')),
          );
        case 'reset':
          final confirmed = await confirmDialog(
            context,
            title: 'Send password reset email?',
            message: 'A password reset link will be emailed to ${member.email}.',
            confirmLabel: 'Send',
          );
          if (!confirmed) return;
          await repository.sendPasswordResetEmail(member.email);
          messenger.showSnackBar(const SnackBar(content: Text('Password reset email sent')));
        case 'edit':
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => StaffFormScreen(existing: member)),
          );
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('$e')));
    }
  }
}
