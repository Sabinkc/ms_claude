import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

import '../../../../core/di/injection_container.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../courses/models/course.dart';
import '../../../courses/repository/course_repository.dart';
import '../../../people/models/teacher_profile.dart';
import '../../../people/repository/people_repository.dart';
import '../../models/batch.dart';
import '../../repository/batch_repository.dart';

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class BatchFormScreen extends StatefulWidget {
  const BatchFormScreen({super.key, this.existing});

  final Batch? existing;

  @override
  State<BatchFormScreen> createState() => _BatchFormScreenState();
}

class _BatchFormScreenState extends State<BatchFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _room;
  late final TextEditingController _capacity;
  late Set<String> _selectedDays;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  String? _courseId;
  String? _teacherId;
  late String _shift;

  bool _isSubmitting = false;
  String? _errorMessage;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _name = TextEditingController(text: existing?.name);
    _room = TextEditingController(text: existing?.room);
    _capacity = TextEditingController(text: existing?.capacity.toString());
    _selectedDays = {...(existing?.scheduleDays ?? const [])};
    _startTime = _parseTime(existing?.startTime);
    _endTime = _parseTime(existing?.endTime);
    _courseId = existing?.courseId;
    _teacherId = existing?.teacherId;
    _shift = existing?.shift ?? Shift.day;
  }

  TimeOfDay? _parseTime(String? value) {
    if (value == null || !value.contains(':')) return null;
    final parts = value.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  String _formatTime(TimeOfDay time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _name.dispose();
    _room.dispose();
    _capacity.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: (isStart ? _startTime : _endTime) ?? TimeOfDay.now(),
    );
    if (picked == null) return;
    setState(() => isStart ? _startTime = picked : _endTime = picked);
  }

  Future<void> _submit({
    required Course selectedCourse,
    required TeacherProfile selectedTeacher,
  }) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDays.isEmpty || _startTime == null || _endTime == null) {
      setState(() => _errorMessage = 'Pick at least one day and both start/end times.');
      return;
    }
    final startMinutes = _startTime!.hour * 60 + _startTime!.minute;
    final endMinutes = _endTime!.hour * 60 + _endTime!.minute;
    if (endMinutes <= startMinutes) {
      setState(() => _errorMessage = 'End time must be after start time.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final repository = sl<BatchRepository>();
    try {
      final orderedDays = _weekdays.where(_selectedDays.contains).toList();
      if (_isEditing) {
        await repository.updateBatch(
          widget.existing!.id,
          teacherId: selectedTeacher.uid,
          teacherName: selectedTeacher.name,
          name: _name.text.trim(),
          scheduleDays: orderedDays,
          startTime: _formatTime(_startTime!),
          endTime: _formatTime(_endTime!),
          room: _room.text.trim(),
          capacity: int.parse(_capacity.text.trim()),
          shift: _shift,
        );
      } else {
        await repository.createBatch(
          courseId: selectedCourse.id,
          courseName: selectedCourse.name,
          teacherId: selectedTeacher.uid,
          teacherName: selectedTeacher.name,
          name: _name.text.trim(),
          scheduleDays: orderedDays,
          startTime: _formatTime(_startTime!),
          endTime: _formatTime(_endTime!),
          room: _room.text.trim(),
          capacity: int.parse(_capacity.text.trim()),
          shift: _shift,
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      setState(() => _errorMessage = '$e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Edit Batch' : 'Add Batch')),
      body: StreamBuilder<List<Course>>(
        stream: sl<CourseRepository>().streamCourses(),
        builder: (context, courseSnapshot) {
          return StreamBuilder<List<TeacherProfile>>(
            stream: sl<PeopleRepository>().streamTeachers(),
            builder: (context, teacherSnapshot) {
              if (!courseSnapshot.hasData || !teacherSnapshot.hasData) {
                return const LoadingIndicator();
              }
              final courses = courseSnapshot.data!;
              final teachers = teacherSnapshot.data!;
              _courseId ??= courses.isNotEmpty ? courses.first.id : null;
              _teacherId ??= teachers.isNotEmpty ? teachers.first.uid : null;

              final selectedCourse = courses.where((c) => c.id == _courseId).firstOrNull;
              final selectedTeacher = teachers.where((t) => t.uid == _teacherId).firstOrNull;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SectionHeader(label: 'Course & teacher'),
                      AppTextField(label: 'Batch name', controller: _name, validator: _required),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _courseId,
                        decoration: const InputDecoration(labelText: 'Course', border: OutlineInputBorder()),
                        items: courses
                            .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                            .toList(),
                        onChanged: _isEditing
                            ? null
                            : (value) => setState(() => _courseId = value),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _teacherId,
                        decoration: const InputDecoration(labelText: 'Teacher', border: OutlineInputBorder()),
                        items: teachers
                            .map((t) => DropdownMenuItem(value: t.uid, child: Text(t.name)))
                            .toList(),
                        onChanged: (value) => setState(() => _teacherId = value),
                      ),
                      const SizedBox(height: 28),
                      const SectionHeader(label: 'Schedule'),
                      DropdownButtonFormField<String>(
                        initialValue: _shift,
                        decoration: const InputDecoration(labelText: 'Shift', border: OutlineInputBorder()),
                        items: Shift.all
                            .map((s) => DropdownMenuItem(value: s, child: Text(Shift.label(s))))
                            .toList(),
                        onChanged: (value) => setState(() => _shift = value ?? _shift),
                      ),
                      const SizedBox(height: 12),
                      Text('Days', style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        children: _weekdays.map((day) {
                          final selected = _selectedDays.contains(day);
                          return FilterChip(
                            label: Text(day),
                            selected: selected,
                            onSelected: (value) => setState(() {
                              if (value) {
                                _selectedDays.add(day);
                              } else {
                                _selectedDays.remove(day);
                              }
                            }),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _pickTime(true),
                              child: Text(_startTime == null ? 'Start time' : _formatTime(_startTime!)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _pickTime(false),
                              child: Text(_endTime == null ? 'End time' : _formatTime(_endTime!)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      const SectionHeader(label: 'Room & capacity'),
                      AppTextField(label: 'Room', controller: _room, validator: _required),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Capacity',
                        controller: _capacity,
                        keyboardType: TextInputType.number,
                        validator: (v) => Validators.positiveInt(v, label: 'Capacity'),
                      ),
                      if (_errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(_errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                      ],
                      const SizedBox(height: 24),
                      PrimaryButton(
                        label: _isEditing ? 'Save changes' : 'Create batch',
                        isLoading: _isSubmitting,
                        onPressed: (selectedCourse == null || selectedTeacher == null)
                            ? null
                            : () => _submit(
                                  selectedCourse: selectedCourse,
                                  selectedTeacher: selectedTeacher,
                                ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String? _required(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Required' : null;
}
