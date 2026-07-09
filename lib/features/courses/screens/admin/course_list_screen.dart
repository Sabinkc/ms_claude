import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../models/course.dart';
import '../../repository/course_repository.dart';
import 'course_form_screen.dart';

class CourseListScreen extends StatelessWidget {
  const CourseListScreen({super.key});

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
      body: StreamBuilder<List<Course>>(
        stream: repository.streamCourses(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorView(message: 'Could not load courses: ${snapshot.error}');
          }
          if (!snapshot.hasData) {
            return const LoadingIndicator();
          }
          final courses = snapshot.data!;
          if (courses.isEmpty) {
            return const EmptyState(
              icon: Icons.menu_book_outlined,
              message: 'No courses yet. Tap + to add one.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: courses.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final course = courses[index];
              return ListTile(
                title: Text(course.name),
                subtitle: Text(
                  '${course.durationWeeks} weeks • ${FeeType.label(course.feeType)} • ₹${course.feeAmount.toStringAsFixed(0)}',
                ),
                trailing: Switch(
                  value: course.isActive,
                  onChanged: (value) => repository.setCourseActive(course.id, value),
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => CourseFormScreen(existing: course)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
