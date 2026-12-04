import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/course.dart';
import '../../models/admin_model.dart';

class CoursesAdminView extends StatefulWidget {
  const CoursesAdminView({super.key});

  @override
  State<CoursesAdminView> createState() {
    return _CoursesAdminViewState();
  }
}

class _CoursesAdminViewState extends State<CoursesAdminView> {
  String _search = '';

  int? _teacherId;
  int? _groupId;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AdminModel>();

    final search = _search.trim().toLowerCase();

    final courses = model.courses.where((course) {
      final matchesSearch =
          search.isEmpty ||
          course.name.toLowerCase().contains(search) ||
          course.code.toLowerCase().contains(search) ||
          course.teacher.toLowerCase().contains(search);

      final matchesTeacher =
          _teacherId == null || course.teacherId == _teacherId;

      final matchesGroup =
          _groupId == null ||
          course.groups.any((group) => group.id == _groupId);

      return matchesSearch && matchesTeacher && matchesGroup;
    }).toList();

    return ListView(
      padding: const EdgeInsets.all(28),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Courses',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${courses.length} of '
                    '${model.courses.length} courses',
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: model.teachers.isEmpty || model.groups.isEmpty
                  ? null
                  : () {
                      showDialog<void>(
                        context: context,
                        builder: (_) {
                          return const _CourseDialog();
                        },
                      );
                    },
              icon: const Icon(Icons.add),
              label: const Text('New course'),
            ),
          ],
        ),

        const SizedBox(height: 24),

        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 420,
              child: TextField(
                decoration: const InputDecoration(
                  labelText: 'Search courses',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) {
                  setState(() {
                    _search = value;
                  });
                },
              ),
            ),

            SizedBox(
              width: 260,
              child: DropdownButtonFormField<int?>(
                key: ValueKey('teacher-$_teacherId'),
                initialValue: _teacherId,
                decoration: const InputDecoration(labelText: 'Teacher'),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('All teachers'),
                  ),
                  ...model.teachers.map((teacher) {
                    return DropdownMenuItem<int?>(
                      value: teacher.id,
                      child: Text(teacher.fullName),
                    );
                  }),
                ],
                onChanged: (value) {
                  setState(() {
                    _teacherId = value;
                  });
                },
              ),
            ),

            SizedBox(
              width: 220,
              child: DropdownButtonFormField<int?>(
                key: ValueKey('group-$_groupId'),
                initialValue: _groupId,
                decoration: const InputDecoration(labelText: 'Group'),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('All groups'),
                  ),
                  ...model.groups.map((group) {
                    return DropdownMenuItem<int?>(
                      value: group.id,
                      child: Text(group.name),
                    );
                  }),
                ],
                onChanged: (value) {
                  setState(() {
                    _groupId = value;
                  });
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 20),

        if (courses.isEmpty)
          const _EmptyCourses()
        else
          Card(
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Code')),
                  DataColumn(label: Text('Course')),
                  DataColumn(label: Text('Default teacher')),
                  DataColumn(label: Text('Groups')),
                  DataColumn(label: Text('Actions')),
                ],
                rows: courses.map((course) {
                  return DataRow(
                    cells: [
                      DataCell(
                        Text(
                          course.code,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      DataCell(Text(course.name)),
                      DataCell(
                        Text(course.teacher.isEmpty ? '—' : course.teacher),
                      ),
                      DataCell(
                        Text(
                          course.groups.isEmpty
                              ? '—'
                              : course.groups
                                    .map((group) => group.name)
                                    .join(', '),
                        ),
                      ),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Edit course',
                              onPressed: () {
                                showDialog<void>(
                                  context: context,
                                  builder: (_) {
                                    return _CourseDialog(course: course);
                                  },
                                );
                              },
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: 'Delete course',
                              color: Theme.of(context).colorScheme.error,
                              onPressed: () {
                                _deleteCourse(context, course);
                              },
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _deleteCourse(BuildContext context, Course course) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('Delete course?'),
              content: Text(
                'Delete '
                '${course.code} · '
                '${course.name}?\n\n'
                'Related schedule entries '
                'will also be removed.',
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, false);
                  },
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(dialogContext).colorScheme.error,
                    foregroundColor: Theme.of(dialogContext)
                        .colorScheme
                        .onError,
                  ),
                  onPressed: () {
                    Navigator.pop(dialogContext, true);
                  },
                  child: const Text('Delete'),
                ),
              ],
            );
          },
        ) ??
        false;

    if (!confirmed || !context.mounted) {
      return;
    }

    final error = await context.read<AdminModel>().deleteCourse(course.id);

    if (!context.mounted) {
      return;
    }

    if (error != null) {
      _showMessage(context, error);
      return;
    }

    _showMessage(context, 'Course deleted.');
  }
}

// =========================================================
// COURSE DIALOG
// =========================================================

class _CourseDialog extends StatefulWidget {
  final Course? course;

  const _CourseDialog({this.course});

  @override
  State<_CourseDialog> createState() {
    return _CourseDialogState();
  }
}

class _CourseDialogState extends State<_CourseDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;

  late final TextEditingController _codeController;

  int? _teacherId;

  final Set<int> _groupIds = {};

  bool _busy = false;

  String? _errorMessage;

  bool get _editing => widget.course != null;

  @override
  void initState() {
    super.initState();

    final course = widget.course;

    _nameController = TextEditingController(text: course?.name ?? '');

    _codeController = TextEditingController(text: course?.code ?? '');

    _teacherId = course?.teacherId;

    _groupIds.addAll(course?.groups.map((group) => group.id) ?? const <int>[]);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();

    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) {
      return;
    }

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_teacherId == null) {
      setState(() {
        _errorMessage = 'Select a teacher.';
      });

      return;
    }

    if (_groupIds.isEmpty) {
      setState(() {
        _errorMessage = 'Select at least one group.';
      });

      return;
    }

    setState(() {
      _busy = true;
      _errorMessage = null;
    });

    final model = context.read<AdminModel>();

    final course = widget.course;

    final error = course == null
        ? await model.createCourse(
            name: _nameController.text.trim(),
            code: _codeController.text.trim().toUpperCase(),
            teacherId: _teacherId!,
            groupIds: _groupIds.toList(),
          )
        : await model.updateCourse(
            id: course.id,
            name: _nameController.text.trim(),
            code: _codeController.text.trim().toUpperCase(),
            teacherId: _teacherId!,
            groupIds: _groupIds.toList(),
          );

    if (!mounted) {
      return;
    }

    if (error != null) {
      setState(() {
        _busy = false;
        _errorMessage = error;
      });

      return;
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AdminModel>();

    return AlertDialog(
      title: Text(_editing ? 'Edit course' : 'New course'),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  enabled: !_busy,
                  decoration: const InputDecoration(
                    labelText: 'Course name',
                    prefixIcon: Icon(Icons.menu_book),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Course name is required';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 14),

                TextFormField(
                  controller: _codeController,
                  enabled: !_busy,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Course code',
                    hintText: 'PAM-301',
                    prefixIcon: Icon(Icons.tag),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Course code is required';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 14),

                DropdownButtonFormField<int>(
                  key: ValueKey('course-teacher-$_teacherId'),
                  initialValue: _teacherId,
                  decoration: const InputDecoration(
                    labelText: 'Default teacher',
                    helperText:
                        'Individual schedule entries may use another teacher.',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  items: model.teachers.map((teacher) {
                    return DropdownMenuItem<int>(
                      value: teacher.id,
                      child: Text(teacher.fullName),
                    );
                  }).toList(),
                  onChanged: _busy
                      ? null
                      : (value) {
                          setState(() {
                            _teacherId = value;
                          });
                        },
                  validator: (value) {
                    if (value == null) {
                      return 'Teacher is required';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 22),

                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Available groups',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Text(
                      '${_groupIds.length} selected',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                Text(
                  'Select every group that may '
                  'have this course. '
                  'Lectures can later contain '
                  'several of these groups.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),

                const SizedBox(height: 10),

                Container(
                  constraints: const BoxConstraints(maxHeight: 260),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: model.groups.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('No groups are available.'),
                        )
                      : ListView(
                          shrinkWrap: true,
                          children: model.groups.map((group) {
                            final selected = _groupIds.contains(group.id);

                            return CheckboxListTile(
                              value: selected,
                              title: Text(group.name),
                              subtitle: Text(
                                '${group.faculty} · '
                                '${group.department}',
                              ),
                              onChanged: _busy
                                  ? null
                                  : (checked) {
                                      setState(() {
                                        if (checked == true) {
                                          _groupIds.add(group.id);
                                        } else {
                                          _groupIds.remove(group.id);
                                        }
                                      });
                                    },
                            );
                          }).toList(),
                        ),
                ),

                if (_errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy
              ? null
              : () {
                  Navigator.pop(context);
                },
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}

// =========================================================
// EMPTY
// =========================================================

class _EmptyCourses extends StatelessWidget {
  const _EmptyCourses();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(
              Icons.menu_book_outlined,
              size: 44,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'No courses found',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            const Text('Create a course or change the current filters.'),
          ],
        ),
      ),
    );
  }
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
