import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../domain/assignment.dart';
import '../domain/course.dart';
import '../models/assignment_model.dart';
import '../models/course_model.dart';
import '../models/student_model.dart';
import '../models/user_model.dart';

class AssignmentFormScreen extends StatefulWidget {
  const AssignmentFormScreen({super.key});

  @override
  State<AssignmentFormScreen> createState() {
    return _AssignmentFormScreenState();
  }
}

class _AssignmentFormScreenState extends State<AssignmentFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();

  final _descriptionController = TextEditingController();

  int? _courseId;
  int? _groupId;

  String _targetMode = 'group';
  String _priority = 'Medium';

  final Set<int> _selectedStudentIds = {};

  DateTime? _deadlineDate;
  TimeOfDay? _deadlineTime;

  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();

    super.dispose();
  }

  Course? _selectedCourse(CourseModel model) {
    if (_courseId == null) {
      return null;
    }

    return model.byId(_courseId!);
  }

  Future<void> _loadStudents() async {
    if (_groupId == null) {
      return;
    }

    await context.read<StudentModel>().load(groupId: _groupId);
  }

  void _selectCourse(Course? course) {
    if (course == null) {
      return;
    }

    setState(() {
      _courseId = course.id;

      _groupId = course.groups.isEmpty ? null : course.groups.first.id;

      _selectedStudentIds.clear();
    });

    if (_targetMode == 'students' && _groupId != null) {
      _loadStudents();
    }
  }

  Future<void> _selectDeadline() async {
    final now = DateTime.now();

    final firstDate = DateTime(now.year, now.month, now.day);

    final date = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 1)),
      firstDate: firstDate,
      lastDate: DateTime(now.year + 3),
    );

    if (date == null || !mounted) {
      return;
    }

    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 18, minute: 0),
    );

    if (time == null || !mounted) {
      return;
    }

    setState(() {
      _deadlineDate = date;
      _deadlineTime = time;
    });
  }

  String _deadlineText() {
    if (_deadlineDate == null || _deadlineTime == null) {
      return 'Select deadline';
    }

    final date = _deadlineDate!;

    final time = _deadlineTime!;

    final day = date.day.toString().padLeft(2, '0');

    final month = date.month.toString().padLeft(2, '0');

    final hour = time.hour.toString().padLeft(2, '0');

    final minute = time.minute.toString().padLeft(2, '0');

    return '$day.$month.${date.year} · '
        '$hour:$minute';
  }

  String _deadlineIso() {
    final date = _deadlineDate!;

    final time = _deadlineTime!;

    final month = date.month.toString().padLeft(2, '0');

    final day = date.day.toString().padLeft(2, '0');

    final hour = time.hour.toString().padLeft(2, '0');

    final minute = time.minute.toString().padLeft(2, '0');

    return '${date.year}-$month-${day}T'
        '$hour:$minute:00';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_deadlineDate == null || _deadlineTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select assignment deadline.')),
      );

      return;
    }

    if (_targetMode == 'students' && _selectedStudentIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least one student.')),
      );

      return;
    }

    setState(() {
      _saving = true;
    });

    final draft = TeacherAssignmentDraft(
      courseId: _courseId!,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      deadline: _deadlineIso(),
      priority: _priority,
      groupId: _targetMode == 'group' ? _groupId : null,
      studentIds: _targetMode == 'students'
          ? _selectedStudentIds.toList()
          : const [],
    );

    final error = await context.read<AssignmentModel>().createForTeacher(draft);

    if (!mounted) {
      return;
    }

    if (error != null) {
      setState(() {
        _saving = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));

      return;
    }

    context.pop();

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('"${draft.title}" created.')));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>().user;

    if (user?.isTeacher != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('New assignment')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Only teachers can create assignments.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final courseModel = context.watch<CourseModel>();

    final studentModel = context.watch<StudentModel>();

    final selectedCourse = _selectedCourse(courseModel);

    final availableGroups = selectedCourse?.groups ?? const [];

    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('New assignment')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Assignment details', style: theme.textTheme.headlineSmall),

            const SizedBox(height: 6),

            Text(
              'Create a task for a whole group or selected students.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),

            const SizedBox(height: 24),

            DropdownButtonFormField<int>(
              isExpanded: true,
              initialValue: _courseId,
              decoration: const InputDecoration(
                labelText: 'Course',
                prefixIcon: Icon(Icons.menu_book_outlined),
              ),
              items: courseModel.courses.map((course) {
                final label = course.code.isEmpty
                    ? course.name
                    : '${course.code} · ${course.name}';

                return DropdownMenuItem<int>(
                  value: course.id,
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: _saving
                  ? null
                  : (id) {
                      if (id == null) {
                        return;
                      }

                      _selectCourse(courseModel.byId(id));
                    },
              validator: (value) {
                if (value == null) {
                  return 'Course is required';
                }

                return null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _titleController,
              enabled: !_saving,
              decoration: const InputDecoration(
                labelText: 'Title',
                prefixIcon: Icon(Icons.assignment_outlined),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Title is required';
                }

                return null;
              },
            ),

            const SizedBox(height: 16),

            TextFormField(
              controller: _descriptionController,
              enabled: !_saving,
              minLines: 3,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Description',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.notes_outlined),
              ),
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              initialValue: _priority,
              decoration: const InputDecoration(
                labelText: 'Priority',
                prefixIcon: Icon(Icons.flag_outlined),
              ),
              items: const [
                DropdownMenuItem(value: 'Low', child: Text('Low')),
                DropdownMenuItem(value: 'Medium', child: Text('Medium')),
                DropdownMenuItem(value: 'High', child: Text('High')),
              ],
              onChanged: _saving
                  ? null
                  : (value) {
                      if (value == null) {
                        return;
                      }

                      setState(() {
                        _priority = value;
                      });
                    },
            ),

            const SizedBox(height: 16),

            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: _saving ? null : _selectDeadline,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Deadline',
                  prefixIcon: Icon(Icons.event_outlined),
                  suffixIcon: Icon(Icons.calendar_month),
                ),
                child: Text(_deadlineText()),
              ),
            ),

            const SizedBox(height: 28),

            Text('Recipients', style: theme.textTheme.titleLarge),

            const SizedBox(height: 12),

            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                  value: 'group',
                  icon: Icon(Icons.groups_outlined),
                  label: Text('Whole group'),
                ),
                ButtonSegment(
                  value: 'students',
                  icon: Icon(Icons.person_search_outlined),
                  label: Text('Students'),
                ),
              ],
              selected: {_targetMode},
              onSelectionChanged: _saving
                  ? null
                  : (selection) {
                      final mode = selection.first;

                      setState(() {
                        _targetMode = mode;

                        _selectedStudentIds.clear();
                      });

                      if (mode == 'students' && _groupId != null) {
                        _loadStudents();
                      }
                    },
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<int>(
              initialValue: _groupId,
              decoration: const InputDecoration(
                labelText: 'Group',
                prefixIcon: Icon(Icons.groups_outlined),
              ),
              items: availableGroups.map((group) {
                return DropdownMenuItem(
                  value: group.id,
                  child: Text(group.name),
                );
              }).toList(),
              onChanged: selectedCourse == null || _saving
                  ? null
                  : (value) {
                      setState(() {
                        _groupId = value;

                        _selectedStudentIds.clear();
                      });

                      if (_targetMode == 'students' && value != null) {
                        _loadStudents();
                      }
                    },
              validator: (value) {
                if (_courseId != null && value == null) {
                  return 'Group is required';
                }

                return null;
              },
            ),

            if (_courseId != null && availableGroups.isEmpty) ...[
              const SizedBox(height: 12),

              Text(
                'This course has no assigned groups.',
                style: TextStyle(color: colorScheme.error),
              ),
            ],

            if (_targetMode == 'students') ...[
              const SizedBox(height: 20),

              Text('Select students', style: theme.textTheme.titleMedium),

              const SizedBox(height: 8),

              if (_groupId == null)
                const Text('Select a course and group first.')
              else if (studentModel.isLoading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (studentModel.error != null)
                Text(
                  studentModel.error!,
                  style: TextStyle(color: colorScheme.error),
                )
              else if (studentModel.students.isEmpty)
                const Text('No students in this group.')
              else
                Card(
                  child: Column(
                    children: studentModel.students.map((student) {
                      final selected = _selectedStudentIds.contains(student.id);

                      return CheckboxListTile(
                        value: selected,
                        title: Text(student.fullName),
                        subtitle: Text(student.email),
                        secondary: const Icon(Icons.person_outline),
                        onChanged: _saving
                            ? null
                            : (value) {
                                setState(() {
                                  if (value == true) {
                                    _selectedStudentIds.add(student.id);
                                  } else {
                                    _selectedStudentIds.remove(student.id);
                                  }
                                });
                              },
                      );
                    }).toList(),
                  ),
                ),
            ],

            const SizedBox(height: 28),

            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_outlined),
              label: Text(_saving ? 'Creating...' : 'Create assignment'),
            ),

            const SizedBox(height: 12),

            OutlinedButton(
              onPressed: _saving
                  ? null
                  : () {
                      context.pop();
                    },
              child: const Text('Cancel'),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
