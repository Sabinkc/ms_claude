import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/load_more_footer.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/search_field.dart';
import '../../../../core/widgets/sort_menu_button.dart';
import '../../models/course.dart';
import '../../repository/course_repository.dart';
import 'course_form_screen.dart';

class CourseListScreen extends StatefulWidget {
  const CourseListScreen({super.key});

  @override
  State<CourseListScreen> createState() => _CourseListScreenState();
}

class _CourseListScreenState extends State<CourseListScreen> {
  static const _sortOptions = [
    SortOption('name', 'Name (A-Z)'),
    SortOption('fee', 'Fee amount'),
    SortOption('duration', 'Duration'),
  ];

  static const _pageSize = 25;

  final _searchController = TextEditingController();
  String _query = '';
  String _sortBy = 'name';
  int _limit = _pageSize;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Course> _applyFilter(List<Course> courses) {
    final filtered = _query.isEmpty
        ? [...courses]
        : courses.where((c) => c.name.toLowerCase().contains(_query.toLowerCase())).toList();
    filtered.sort((a, b) => switch (_sortBy) {
          'fee' => a.feeAmount.compareTo(b.feeAmount),
          'duration' => a.durationWeeks.compareTo(b.durationWeeks),
          _ => a.name.compareTo(b.name),
        });
    return filtered;
  }

  Future<void> _toggleActive(BuildContext context, CourseRepository repository, Course course) async {
    if (course.isActive) {
      final confirmed = await confirmDialog(
        context,
        title: 'Deactivate course?',
        message: '${course.name} will be hidden from new batch creation. Existing batches are unaffected.',
        confirmLabel: 'Deactivate',
        isDestructive: true,
      );
      if (!confirmed) return;
    }
    await repository.setCourseActive(course.id, !course.isActive);
  }

  @override
  Widget build(BuildContext context) {
    final repository = sl<CourseRepository>();

    return Scaffold(
      appBar: AppBar(title: const Text('Courses')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CourseFormScreen()),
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
                    hintText: 'Search courses',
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
          Expanded(
            child: StreamBuilder<List<Course>>(
              stream: repository.streamCourses(limit: _limit),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return ErrorView(
                    message: 'Could not load courses: ${snapshot.error}',
                    onRetry: () => setState(() {}),
                  );
                }
                if (!snapshot.hasData) {
                  return const LoadingIndicator();
                }
                final allCourses = snapshot.data!;
                final hasMore = allCourses.length >= _limit;
                if (allCourses.isEmpty) {
                  return EmptyState(
                    icon: Icons.menu_book_outlined,
                    message: 'No courses yet.',
                    actionLabel: 'Add course',
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CourseFormScreen()),
                    ),
                  );
                }
                final courses = _applyFilter(allCourses);
                if (courses.isEmpty) {
                  return const EmptyState(icon: Icons.search_off, message: 'No courses match your search.');
                }
                return RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: courses.length + (hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      if (index == courses.length) {
                        return LoadMoreFooter(
                          onLoadMore: () => setState(() => _limit += _pageSize),
                        );
                      }
                      final course = courses[index];
                      return ListTile(
                        title: Text(course.name),
                        subtitle: Text(
                          '${course.durationWeeks} weeks • ${FeeType.label(course.feeType)} • ₹${course.feeAmount.toStringAsFixed(0)}',
                        ),
                        trailing: Switch(
                          value: course.isActive,
                          onChanged: (_) => _toggleActive(context, repository, course),
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => CourseFormScreen(existing: course)),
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
}
