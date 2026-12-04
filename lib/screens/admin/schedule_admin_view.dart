import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../domain/course.dart';
import '../../domain/schedule_change.dart';
import '../../domain/schedule_entry.dart';
import '../../models/admin_model.dart';
import '../../models/theme_model.dart';

class ScheduleAdminView extends StatefulWidget {
  const ScheduleAdminView({super.key});

  @override
  State<ScheduleAdminView> createState() {
    return _ScheduleAdminViewState();
  }
}

class _ScheduleAdminViewState extends State<ScheduleAdminView> {
  String _search = '';

  int? _groupId;
  int? _teacherId;
  int? _courseId;

  String? _sessionType;
  String? _weekday;
  String? _weekType;

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AdminModel>();
    final themeModel = context.watch<ThemeModel>();

    final query = _search.trim().toLowerCase();

    final schedule = model.schedule.where((entry) {
      final searchable = [
        entry.course?.code ?? '',
        entry.course?.name ?? '',
        entry.teacher?.name ?? '',
        entry.room,
        entry.groupsLabel,
      ].join(' ').toLowerCase();

      final matchesSearch = query.isEmpty || searchable.contains(query);

      final matchesGroup =
          _groupId == null || entry.groups.any((group) => group.id == _groupId);

      final matchesTeacher =
          _teacherId == null || entry.teacher?.id == _teacherId;

      final matchesCourse = _courseId == null || entry.courseId == _courseId;

      final matchesType =
          _sessionType == null || entry.sessionType == _sessionType;

      final matchesDay = _weekday == null || entry.weekday == _weekday;

      final matchesWeek = _weekType == null || entry.weekType == _weekType;

      return matchesSearch &&
          matchesGroup &&
          matchesTeacher &&
          matchesCourse &&
          matchesType &&
          matchesDay &&
          matchesWeek;
    }).toList();

    final replacements = model.replacements
        .where((item) => !item.isSwap)
        .toList();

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
                    'Schedule',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${schedule.length} of '
                    '${model.schedule.length} lessons',
                  ),
                ],
              ),
            ),

            OutlinedButton.icon(
              onPressed: model.schedule.length < 2
                  ? null
                  : () {
                      showDialog<void>(
                        context: context,
                        builder: (_) {
                          return const _SwapDialog();
                        },
                      );
                    },
              icon: const Icon(Icons.swap_horiz),
              label: const Text('Swap lessons'),
            ),

            const SizedBox(width: 10),

            OutlinedButton.icon(
              onPressed: model.schedule.isEmpty
                  ? null
                  : () {
                      showDialog<void>(
                        context: context,
                        builder: (_) {
                          return const _ReplacementDialog();
                        },
                      );
                    },
              icon: const Icon(Icons.published_with_changes),
              label: const Text('Replacement'),
            ),

            const SizedBox(width: 10),

            FilledButton.icon(
              onPressed: model.courses.isEmpty || model.teachers.isEmpty
                  ? null
                  : () {
                      showDialog<void>(
                        context: context,
                        builder: (_) {
                          return const _ScheduleDialog();
                        },
                      );
                    },
              icon: const Icon(Icons.add),
              label: const Text('Add lesson'),
            ),
          ],
        ),

        const SizedBox(height: 22),

        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 330,
              child: TextField(
                decoration: const InputDecoration(
                  labelText: 'Search schedule',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (value) {
                  setState(() {
                    _search = value;
                  });
                },
              ),
            ),

            _NullableDropdown<int>(
              width: 180,
              label: 'Group',
              value: _groupId,
              items: model.groups
                  .map((group) => MapEntry(group.id, group.name))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _groupId = value;
                });
              },
            ),

            _NullableDropdown<int>(
              width: 220,
              label: 'Teacher',
              value: _teacherId,
              items: model.teachers
                  .map((teacher) => MapEntry(teacher.id, teacher.fullName))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _teacherId = value;
                });
              },
            ),

            _NullableDropdown<int>(
              width: 210,
              label: 'Course',
              value: _courseId,
              items: model.courses
                  .map((course) => MapEntry(course.id, course.code))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _courseId = value;
                });
              },
            ),

            _NullableDropdown<String>(
              width: 170,
              label: 'Type',
              value: _sessionType,
              items: const [
                MapEntry('lecture', 'Lecture'),
                MapEntry('seminar', 'Seminar'),
                MapEntry('laboratory', 'Laboratory'),
              ],
              onChanged: (value) {
                setState(() {
                  _sessionType = value;
                });
              },
            ),

            _NullableDropdown<String>(
              width: 170,
              label: 'Day',
              value: _weekday,
              items: _weekdays.map((day) => MapEntry(day, day)).toList(),
              onChanged: (value) {
                setState(() {
                  _weekday = value;
                });
              },
            ),

            _NullableDropdown<String>(
              width: 150,
              label: 'Week',
              value: _weekType,
              items: const [
                MapEntry('all', 'All'),
                MapEntry('odd', 'Odd'),
                MapEntry('even', 'Even'),
              ],
              onChanged: (value) {
                setState(() {
                  _weekType = value;
                });
              },
            ),
          ],
        ),

        const SizedBox(height: 24),

        if (schedule.isEmpty)
          const _EmptyCard(
            icon: Icons.calendar_month_outlined,
            text: 'No lessons match the selected filters.',
          )
        else
          ...schedule.map(
            (entry) => _AdminScheduleCard(
              entry: entry,
              themeModel: themeModel,
              onEdit: () {
                showDialog<void>(
                  context: context,
                  builder: (_) {
                    return _ScheduleDialog(entry: entry);
                  },
                );
              },
              onDelete: () {
                _deleteSchedule(context, entry);
              },
            ),
          ),

        const SizedBox(height: 34),

        Row(
          children: [
            Expanded(
              child: Text(
                'Schedule changes',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            Text(
              '${replacements.length} replacements · '
              '${model.swaps.length} swaps',
            ),
          ],
        ),

        const SizedBox(height: 16),

        if (replacements.isEmpty && model.swaps.isEmpty)
          const _EmptyCard(
            icon: Icons.swap_horiz,
            text: 'No replacements or swaps.',
          ),

        ...replacements.map(
          (replacement) => _ReplacementCard(
            replacement: replacement,
            onEdit: () {
              showDialog<void>(
                context: context,
                builder: (_) {
                  return _ReplacementDialog(replacement: replacement);
                },
              );
            },
            onDelete: () {
              _deleteReplacement(context, replacement);
            },
          ),
        ),

        ...model.swaps.map(
          (swap) => _SwapCard(
            swap: swap,
            onEdit: () {
              showDialog<void>(
                context: context,
                builder: (_) {
                  return _SwapDialog(swap: swap);
                },
              );
            },
            onDelete: () {
              _deleteSwap(context, swap);
            },
          ),
        ),

        const SizedBox(height: 40),
      ],
    );
  }

  Future<void> _deleteSchedule(
    BuildContext context,
    ScheduleEntry entry,
  ) async {
    final confirmed = await _confirm(
      context,
      'Delete lesson?',
      '${entry.course?.code ?? ''} '
          '${entry.sessionTypeLabel} · '
          '${entry.weekday} '
          '${entry.startTime}',
    );

    if (!confirmed || !context.mounted) {
      return;
    }

    final error = await context.read<AdminModel>().deleteScheduleEntry(
      entry.id,
    );

    if (!context.mounted) {
      return;
    }

    _result(context, error, 'Lesson deleted.');
  }

  Future<void> _deleteReplacement(
    BuildContext context,
    ScheduleReplacement replacement,
  ) async {
    final confirmed = await _confirm(
      context,
      'Delete replacement?',
      '${_dateText(replacement.date)} · '
          '${replacement.original.course?.code ?? ''} → '
          '${replacement.effective.course?.code ?? ''}',
    );

    if (!confirmed || !context.mounted) {
      return;
    }

    final error = await context.read<AdminModel>().deleteReplacement(
      replacement.id,
    );

    if (!context.mounted) {
      return;
    }

    _result(context, error, 'Replacement deleted.');
  }

  Future<void> _deleteSwap(BuildContext context, ScheduleSwap swap) async {
    final confirmed = await _confirm(
      context,
      'Delete lesson swap?',
      'Both replacements in this swap '
          'will be removed.',
    );

    if (!confirmed || !context.mounted) {
      return;
    }

    final error = await context.read<AdminModel>().deleteSwap(swap.id);

    if (!context.mounted) {
      return;
    }

    _result(context, error, 'Swap deleted.');
  }
}

// =========================================================
// SCHEDULE CARD
// =========================================================

class _AdminScheduleCard extends StatelessWidget {
  final ScheduleEntry entry;
  final ThemeModel themeModel;

  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AdminScheduleCard({
    required this.entry,
    required this.themeModel,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final color = themeModel.sessionColor(entry.sessionType, theme.brightness);

    final foreground = themeModel.sessionForeground(
      entry.sessionType,
      theme.brightness,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Row(
          children: [
            Container(width: 7, height: 116, color: color),

            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 110,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          Text(
                            entry.startTime,
                            style: TextStyle(
                              color: foreground,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            entry.endTime,
                            style: TextStyle(color: foreground),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 16),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              _Tag(
                                text: entry.sessionTypeLabel,
                                color: color,
                                foreground: foreground,
                              ),
                              _Tag(text: entry.weekType.toUpperCase()),
                            ],
                          ),

                          const SizedBox(height: 8),

                          Text(
                            '${entry.course?.code ?? ''} · '
                            '${entry.course?.name ?? ''}',
                            style: theme.textTheme.titleMedium,
                          ),

                          const SizedBox(height: 5),

                          Text(
                            '${entry.weekday} · '
                            '${entry.teacher?.name ?? '—'} · '
                            'Room ${entry.room}',
                          ),

                          const SizedBox(height: 3),

                          Text(
                            entry.groupsLabel,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),

                    IconButton(
                      tooltip: 'Edit lesson',
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                    ),

                    IconButton(
                      tooltip: 'Delete lesson',
                      color: theme.colorScheme.error,
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// ADD / EDIT LESSON
// =========================================================

class _ScheduleDialog extends StatefulWidget {
  final ScheduleEntry? entry;

  const _ScheduleDialog({this.entry});

  @override
  State<_ScheduleDialog> createState() {
    return _ScheduleDialogState();
  }
}

class _ScheduleDialogState extends State<_ScheduleDialog> {
  final _formKey = GlobalKey<FormState>();

  int? _courseId;
  int? _teacherId;

  String _sessionType = 'lecture';

  String _weekday = 'Monday';

  String _weekType = 'all';

  final Set<int> _groupIds = {};

  late final TextEditingController _startController;

  late final TextEditingController _endController;

  late final TextEditingController _roomController;

  bool _busy = false;

  String? _error;

  @override
  void initState() {
    super.initState();

    final entry = widget.entry;

    _courseId = entry?.courseId;

    _teacherId = entry?.teacher?.id;

    _sessionType = entry?.sessionType ?? 'lecture';

    _weekday = entry?.weekday ?? 'Monday';

    _weekType = entry?.weekType ?? 'all';

    _groupIds.addAll(entry?.groups.map((group) => group.id) ?? const <int>[]);

    _startController = TextEditingController(text: entry?.startTime ?? '08:00');

    _endController = TextEditingController(text: entry?.endTime ?? '09:30');

    _roomController = TextEditingController(text: entry?.room ?? '');
  }

  @override
  void dispose() {
    _startController.dispose();
    _endController.dispose();
    _roomController.dispose();

    super.dispose();
  }

  Course? _selectedCourse(AdminModel model) {
    for (final course in model.courses) {
      if (course.id == _courseId) {
        return course;
      }
    }

    return null;
  }

  void _selectCourse(AdminModel model, int? value) {
    setState(() {
      _courseId = value;

      final course = _selectedCourse(model);

      if (course == null) {
        return;
      }

      _teacherId = course.teacherId;

      final allowed = course.groups.map((group) => group.id).toSet();

      _groupIds.removeWhere((id) => !allowed.contains(id));
    });
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AdminModel>();

    final course = _selectedCourse(model);

    final groups = course?.groups ?? const [];

    return AlertDialog(
      title: Text(widget.entry == null ? 'Add lesson' : 'Edit lesson'),
      content: SizedBox(
        width: 720,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<int>(
                  key: ValueKey('schedule-course-${_courseId ?? 'none'}'),
                  initialValue: _courseId,
                  decoration: const InputDecoration(
                    labelText: 'Course',
                    prefixIcon: Icon(Icons.menu_book),
                  ),
                  items: model.courses.map((course) {
                    return DropdownMenuItem<int>(
                      value: course.id,
                      child: Text(
                        '${course.code} · '
                        '${course.name}',
                      ),
                    );
                  }).toList(),
                  onChanged: _busy
                      ? null
                      : (value) {
                          _selectCourse(model, value);
                        },
                  validator: (value) {
                    if (value == null) {
                      return 'Course is required';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 14),

                DropdownButtonFormField<String>(
                  key: ValueKey('schedule-type-$_sessionType'),
                  initialValue: _sessionType,
                  decoration: const InputDecoration(labelText: 'Lesson type'),
                  items: const [
                    DropdownMenuItem<String>(
                      value: 'lecture',
                      child: Text('Lecture'),
                    ),
                    DropdownMenuItem<String>(
                      value: 'seminar',
                      child: Text('Seminar'),
                    ),
                    DropdownMenuItem<String>(
                      value: 'laboratory',
                      child: Text('Laboratory'),
                    ),
                  ],
                  onChanged: _busy
                      ? null
                      : (value) {
                          if (value == null) {
                            return;
                          }

                          setState(() {
                            _sessionType = value;

                            if (value != 'lecture' && _groupIds.length > 1) {
                              final first = _groupIds.first;

                              _groupIds
                                ..clear()
                                ..add(first);
                            }
                          });
                        },
                ),

                const SizedBox(height: 14),

                DropdownButtonFormField<int>(
                  key: ValueKey('schedule-teacher-${_teacherId ?? 'none'}'),
                  initialValue: _teacherId,
                  decoration: const InputDecoration(
                    labelText: 'Teacher',
                    helperText: 'Can differ from the default course teacher',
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

                const SizedBox(height: 20),

                Text(
                  _sessionType == 'lecture'
                      ? 'Groups — select one or more'
                      : 'Group — select exactly one',
                  style: Theme.of(context).textTheme.titleMedium,
                ),

                const SizedBox(height: 8),

                if (course == null)
                  const _InfoBox(text: 'Select a course first.')
                else if (groups.isEmpty)
                  const _InfoBox(text: 'This course has no assigned groups.')
                else
                  Container(
                    constraints: const BoxConstraints(maxHeight: 230),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ListView(
                      shrinkWrap: true,
                      children: groups.map((group) {
                        final selected = _groupIds.contains(group.id);

                        if (_sessionType == 'lecture') {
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
                        }

                        return ListTile(
                          leading: Icon(
                            selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: selected
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                          ),
                          title: Text(group.name),
                          subtitle: Text(
                            '${group.faculty} · '
                            '${group.department}',
                          ),
                          selected: selected,
                          onTap: _busy
                              ? null
                              : () {
                                  setState(() {
                                    _groupIds
                                      ..clear()
                                      ..add(group.id);
                                  });
                                },
                        );
                      }).toList(),
                    ),
                  ),

                const SizedBox(height: 16),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('schedule-day-$_weekday'),
                        initialValue: _weekday,
                        decoration: const InputDecoration(labelText: 'Day'),
                        items: _weekdays.map((day) {
                          return DropdownMenuItem<String>(
                            value: day,
                            child: Text(day),
                          );
                        }).toList(),
                        onChanged: _busy
                            ? null
                            : (value) {
                                if (value == null) {
                                  return;
                                }

                                setState(() {
                                  _weekday = value;
                                });
                              },
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('schedule-week-$_weekType'),
                        initialValue: _weekType,
                        decoration: const InputDecoration(
                          labelText: 'Academic week',
                        ),
                        items: const [
                          DropdownMenuItem<String>(
                            value: 'all',
                            child: Text('All'),
                          ),
                          DropdownMenuItem<String>(
                            value: 'odd',
                            child: Text('Odd'),
                          ),
                          DropdownMenuItem<String>(
                            value: 'even',
                            child: Text('Even'),
                          ),
                        ],
                        onChanged: _busy
                            ? null
                            : (value) {
                                if (value == null) {
                                  return;
                                }

                                setState(() {
                                  _weekType = value;
                                });
                              },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _startController,
                        enabled: !_busy,
                        decoration: const InputDecoration(
                          labelText: 'Start',
                          hintText: '10:00',
                          prefixIcon: Icon(Icons.schedule),
                        ),
                        validator: _timeValidator,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: TextFormField(
                        controller: _endController,
                        enabled: !_busy,
                        decoration: const InputDecoration(
                          labelText: 'End',
                          hintText: '11:30',
                          prefixIcon: Icon(Icons.schedule),
                        ),
                        validator: _timeValidator,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: TextFormField(
                        controller: _roomController,
                        enabled: !_busy,
                        decoration: const InputDecoration(
                          labelText: 'Room',
                          hintText: '403',
                          prefixIcon: Icon(Icons.meeting_room_outlined),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Required';
                          }

                          return null;
                        },
                      ),
                    ),
                  ],
                ),

                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _error!,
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
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_courseId == null || _teacherId == null) {
      setState(() {
        _error = 'Select course and teacher.';
      });

      return;
    }

    if (_groupIds.isEmpty) {
      setState(() {
        _error = 'Select at least one group.';
      });

      return;
    }

    if (_sessionType != 'lecture' && _groupIds.length != 1) {
      setState(() {
        _error = 'Seminar and laboratory require exactly one group.';
      });

      return;
    }

    final start = _startController.text.trim();

    final end = _endController.text.trim();

    if (end.compareTo(start) <= 0) {
      setState(() {
        _error = 'End time must be later than start time.';
      });

      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final model = context.read<AdminModel>();

    final entry = widget.entry;

    final error = entry == null
        ? await model.createScheduleEntry(
            courseId: _courseId!,
            teacherId: _teacherId!,
            groupIds: _groupIds.toList(),
            sessionType: _sessionType,
            weekday: _weekday,
            startTime: start,
            endTime: end,
            room: _roomController.text.trim(),
            weekType: _weekType,
          )
        : await model.updateScheduleEntry(
            id: entry.id,
            courseId: _courseId!,
            teacherId: _teacherId!,
            groupIds: _groupIds.toList(),
            sessionType: _sessionType,
            weekday: _weekday,
            startTime: start,
            endTime: end,
            room: _roomController.text.trim(),
            weekType: _weekType,
          );

    if (!mounted) {
      return;
    }

    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });

      return;
    }

    Navigator.pop(context);
  }
}

// =========================================================
// SINGLE REPLACEMENT
// =========================================================

class _ReplacementDialog extends StatefulWidget {
  final ScheduleReplacement? replacement;

  const _ReplacementDialog({this.replacement});

  @override
  State<_ReplacementDialog> createState() {
    return _ReplacementDialogState();
  }
}

class _ReplacementDialogState extends State<_ReplacementDialog> {
  int? _entryId;
  int? _courseId;
  int? _teacherId;

  String _sessionType = 'lecture';

  DateTime? _date;

  late final TextEditingController _start;

  late final TextEditingController _end;

  late final TextEditingController _room;

  late final TextEditingController _reason;

  bool _busy = false;

  String? _error;

  @override
  void initState() {
    super.initState();

    final replacement = widget.replacement;

    if (replacement != null) {
      _entryId = replacement.scheduleEntryId;

      _courseId = replacement.effective.courseId;

      _teacherId = replacement.effective.teacher?.id;

      _sessionType = replacement.effective.sessionType;

      _date = replacement.date;
    }

    _start = TextEditingController(
      text: replacement?.effective.startTime ?? '',
    );

    _end = TextEditingController(text: replacement?.effective.endTime ?? '');

    _room = TextEditingController(text: replacement?.effective.room ?? '');

    _reason = TextEditingController(text: replacement?.reason ?? '');
  }

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    _room.dispose();
    _reason.dispose();

    super.dispose();
  }

  ScheduleEntry? _entry(AdminModel model) {
    for (final item in model.schedule) {
      if (item.id == _entryId) {
        return item;
      }
    }

    return null;
  }

  List<Course> _courses(AdminModel model) {
    final entry = _entry(model);

    if (entry == null) {
      return model.courses;
    }

    final requiredGroups = entry.groups.map((group) => group.id).toSet();

    return model.courses.where((course) {
      final available = course.groups.map((group) => group.id).toSet();

      return available.containsAll(requiredGroups);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AdminModel>();

    final entry = _entry(model);

    final courses = _courses(model);

    return AlertDialog(
      title: Text(
        widget.replacement == null ? 'Single replacement' : 'Edit replacement',
      ),
      content: SizedBox(
        width: 680,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                key: ValueKey('replacement-entry-${_entryId ?? 'none'}'),
                initialValue: _entryId,
                decoration: const InputDecoration(
                  labelText: 'Original lesson',
                  prefixIcon: Icon(Icons.calendar_month_outlined),
                ),
                items: model.schedule.map((item) {
                  return DropdownMenuItem<int>(
                    value: item.id,
                    child: Text(_entryLabel(item)),
                  );
                }).toList(),
                onChanged: _busy
                    ? null
                    : (value) {
                        setState(() {
                          _entryId = value;

                          _date = null;

                          final item = _entry(model);

                          if (item == null) {
                            return;
                          }

                          _courseId = item.courseId;

                          _teacherId = item.teacher?.id;

                          _sessionType = item.sessionType;

                          _start.text = item.startTime;

                          _end.text = item.endTime;

                          _room.text = item.room;
                        });
                      },
              ),

              const SizedBox(height: 14),

              _DateButton(
                label: 'Replacement date',
                date: _date,
                entry: entry,
                onChanged: (date) {
                  setState(() {
                    _date = date;
                  });
                },
              ),

              const SizedBox(height: 14),

              DropdownButtonFormField<int>(
                key: ValueKey('replacement-course-${_courseId ?? 'none'}'),
                initialValue: _courseId,
                decoration: const InputDecoration(
                  labelText: 'Replacement course',
                  prefixIcon: Icon(Icons.menu_book),
                ),
                items: courses.map((course) {
                  return DropdownMenuItem<int>(
                    value: course.id,
                    child: Text(
                      '${course.code} · '
                      '${course.name}',
                    ),
                  );
                }).toList(),
                onChanged: _busy
                    ? null
                    : (value) {
                        setState(() {
                          _courseId = value;

                          for (final course in courses) {
                            if (course.id == value) {
                              _teacherId = course.teacherId;
                              break;
                            }
                          }
                        });
                      },
              ),

              const SizedBox(height: 14),

              DropdownButtonFormField<int>(
                key: ValueKey('replacement-teacher-${_teacherId ?? 'none'}'),
                initialValue: _teacherId,
                decoration: const InputDecoration(
                  labelText: 'Teacher',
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
              ),

              const SizedBox(height: 14),

              DropdownButtonFormField<String>(
                key: ValueKey('replacement-type-$_sessionType'),
                initialValue: _sessionType,
                decoration: const InputDecoration(labelText: 'Lesson type'),
                items: const [
                  DropdownMenuItem<String>(
                    value: 'lecture',
                    child: Text('Lecture'),
                  ),
                  DropdownMenuItem<String>(
                    value: 'seminar',
                    child: Text('Seminar'),
                  ),
                  DropdownMenuItem<String>(
                    value: 'laboratory',
                    child: Text('Laboratory'),
                  ),
                ],
                onChanged: _busy
                    ? null
                    : (value) {
                        if (value == null) {
                          return;
                        }

                        setState(() {
                          _sessionType = value;
                        });
                      },
              ),

              const SizedBox(height: 14),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _start,
                      enabled: !_busy,
                      decoration: const InputDecoration(
                        labelText: 'Start',
                        hintText: '10:00',
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: TextField(
                      controller: _end,
                      enabled: !_busy,
                      decoration: const InputDecoration(
                        labelText: 'End',
                        hintText: '11:30',
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: TextField(
                      controller: _room,
                      enabled: !_busy,
                      decoration: const InputDecoration(labelText: 'Room'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              TextField(
                controller: _reason,
                enabled: !_busy,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Reason',
                  hintText: 'Teacher unavailable',
                ),
              ),

              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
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
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (_entryId == null ||
        _courseId == null ||
        _teacherId == null ||
        _date == null ||
        _start.text.trim().isEmpty ||
        _end.text.trim().isEmpty ||
        _room.text.trim().isEmpty) {
      setState(() {
        _error = 'Fill all required fields.';
      });

      return;
    }

    if (_timeValidator(_start.text) != null ||
        _timeValidator(_end.text) != null) {
      setState(() {
        _error = 'Time must use HH:MM format.';
      });

      return;
    }

    if (_end.text.trim().compareTo(_start.text.trim()) <= 0) {
      setState(() {
        _error = 'End time must be later than start time.';
      });

      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final model = context.read<AdminModel>();

    final replacement = widget.replacement;

    final error = replacement == null
        ? await model.createReplacement(
            scheduleEntryId: _entryId!,
            date: _date!,
            courseId: _courseId!,
            teacherId: _teacherId!,
            sessionType: _sessionType,
            startTime: _start.text.trim(),
            endTime: _end.text.trim(),
            room: _room.text.trim(),
            reason: _reason.text.trim(),
          )
        : await model.updateReplacement(
            id: replacement.id,
            scheduleEntryId: _entryId!,
            date: _date!,
            courseId: _courseId!,
            teacherId: _teacherId!,
            sessionType: _sessionType,
            startTime: _start.text.trim(),
            endTime: _end.text.trim(),
            room: _room.text.trim(),
            reason: _reason.text.trim(),
          );

    if (!mounted) {
      return;
    }

    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });

      return;
    }

    Navigator.pop(context);
  }
}

// =========================================================
// SWAP
// =========================================================

class _SwapDialog extends StatefulWidget {
  final ScheduleSwap? swap;

  const _SwapDialog({this.swap});

  @override
  State<_SwapDialog> createState() {
    return _SwapDialogState();
  }
}

class _SwapDialogState extends State<_SwapDialog> {
  int? _firstEntryId;
  int? _secondEntryId;

  DateTime? _firstDate;
  DateTime? _secondDate;

  late final TextEditingController _reason;

  bool _busy = false;

  String? _error;

  @override
  void initState() {
    super.initState();

    final swap = widget.swap;

    if (swap != null && swap.replacements.length >= 2) {
      final first = swap.replacements[0];

      final second = swap.replacements[1];

      _firstEntryId = first.scheduleEntryId;

      _secondEntryId = second.scheduleEntryId;

      _firstDate = first.date;

      _secondDate = second.date;
    }

    _reason = TextEditingController(text: swap?.reason ?? '');
  }

  @override
  void dispose() {
    _reason.dispose();

    super.dispose();
  }

  ScheduleEntry? _find(AdminModel model, int? id) {
    if (id == null) {
      return null;
    }

    for (final entry in model.schedule) {
      if (entry.id == id) {
        return entry;
      }
    }

    return null;
  }

  List<ScheduleEntry> _secondOptions(AdminModel model) {
    final first = _find(model, _firstEntryId);

    if (first == null) {
      return model.schedule;
    }

    final firstGroups = first.groups.map((group) => group.id).toSet();

    return model.schedule.where((entry) {
      if (entry.id == first.id) {
        return false;
      }

      final groups = entry.groups.map((group) => group.id).toSet();

      return groups.length == firstGroups.length &&
          groups.containsAll(firstGroups);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AdminModel>();

    final secondOptions = _secondOptions(model);

    final firstEntry = _find(model, _firstEntryId);

    final secondEntry = _find(model, _secondEntryId);

    return AlertDialog(
      title: Text(widget.swap == null ? 'Swap lessons' : 'Edit lesson swap'),
      content: SizedBox(
        width: 700,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                key: ValueKey('swap-first-${_firstEntryId ?? 'none'}'),
                initialValue: _firstEntryId,
                decoration: const InputDecoration(labelText: 'First lesson'),
                items: model.schedule.map((entry) {
                  return DropdownMenuItem<int>(
                    value: entry.id,
                    child: Text(_entryLabel(entry)),
                  );
                }).toList(),
                onChanged: _busy
                    ? null
                    : (value) {
                        setState(() {
                          _firstEntryId = value;

                          _firstDate = null;

                          final options = _secondOptions(model);

                          if (!options.any(
                            (entry) => entry.id == _secondEntryId,
                          )) {
                            _secondEntryId = null;

                            _secondDate = null;
                          }
                        });
                      },
              ),

              const SizedBox(height: 12),

              _DateButton(
                label: 'First date',
                date: _firstDate,
                entry: firstEntry,
                onChanged: (date) {
                  setState(() {
                    _firstDate = date;
                  });
                },
              ),

              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Divider(),
              ),

              DropdownButtonFormField<int>(
                key: ValueKey(
                  'swap-second-${_firstEntryId ?? 'none'}-${_secondEntryId ?? 'none'}',
                ),
                initialValue:
                    secondOptions.any((entry) => entry.id == _secondEntryId)
                    ? _secondEntryId
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Second lesson',
                  helperText:
                      'Only lessons with the same group set are available',
                ),
                items: secondOptions.map((entry) {
                  return DropdownMenuItem<int>(
                    value: entry.id,
                    child: Text(_entryLabel(entry)),
                  );
                }).toList(),
                onChanged: _busy
                    ? null
                    : (value) {
                        setState(() {
                          _secondEntryId = value;

                          _secondDate = null;
                        });
                      },
              ),

              const SizedBox(height: 12),

              _DateButton(
                label: 'Second date',
                date: _secondDate,
                entry: secondEntry,
                onChanged: (date) {
                  setState(() {
                    _secondDate = date;
                  });
                },
              ),

              const SizedBox(height: 16),

              TextField(
                controller: _reason,
                enabled: !_busy,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Reason',
                  hintText: 'Teacher unavailable',
                ),
              ),

              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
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
          onPressed: _busy ? null : _save,
          child: Text(_busy ? 'Saving...' : 'Save swap'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (_firstEntryId == null ||
        _secondEntryId == null ||
        _firstDate == null ||
        _secondDate == null) {
      setState(() {
        _error = 'Select both lessons and dates.';
      });

      return;
    }

    if (_firstEntryId == _secondEntryId) {
      setState(() {
        _error = 'Select two different lessons.';
      });

      return;
    }

    if (_sameDate(_firstDate!, _secondDate!)) {
      setState(() {
        _error = 'Select two different dates.';
      });

      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final model = context.read<AdminModel>();

    final swap = widget.swap;

    final error = swap == null
        ? await model.createSwap(
            firstScheduleEntryId: _firstEntryId!,
            firstDate: _firstDate!,
            secondScheduleEntryId: _secondEntryId!,
            secondDate: _secondDate!,
            reason: _reason.text.trim(),
          )
        : await model.updateSwap(
            id: swap.id,
            firstScheduleEntryId: _firstEntryId!,
            firstDate: _firstDate!,
            secondScheduleEntryId: _secondEntryId!,
            secondDate: _secondDate!,
            reason: _reason.text.trim(),
          );

    if (!mounted) {
      return;
    }

    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });

      return;
    }

    Navigator.pop(context);
  }
}

// =========================================================
// CHANGE CARDS
// =========================================================

class _ReplacementCard extends StatelessWidget {
  final ScheduleReplacement replacement;

  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ReplacementCard({
    required this.replacement,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.published_with_changes),
        title: Text(
          '${_dateText(replacement.date)} · '
          '${replacement.original.course?.code ?? ''} → '
          '${replacement.effective.course?.code ?? ''}',
        ),
        subtitle: Text(
          replacement.reason.isEmpty
              ? 'Single replacement'
              : replacement.reason,
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Edit replacement',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Delete replacement',
              onPressed: onDelete,
              color: Theme.of(context).colorScheme.error,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }
}

class _SwapCard extends StatelessWidget {
  final ScheduleSwap swap;

  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _SwapCard({
    required this.swap,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final lines = swap.replacements
        .map((item) {
          return '${_dateText(item.date)}: '
              '${item.original.course?.code ?? ''} → '
              '${item.effective.course?.code ?? ''}';
        })
        .join('\n');

    return Card(
      child: ListTile(
        leading: const Icon(Icons.swap_horiz),
        title: const Text('Lesson swap'),
        subtitle: Text(
          '$lines'
          '${swap.reason.isEmpty ? '' : '\n${swap.reason}'}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Edit swap',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Delete swap',
              onPressed: onDelete,
              color: Theme.of(context).colorScheme.error,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
      ),
    );
  }
}

// =========================================================
// SMALL WIDGETS
// =========================================================

class _Tag extends StatelessWidget {
  final String text;

  final Color? color;
  final Color? foreground;

  const _Tag({required this.text, this.color, this.foreground});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  final String text;

  const _InfoBox({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String text;

  const _EmptyCard({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [Icon(icon), const SizedBox(width: 12), Text(text)],
        ),
      ),
    );
  }
}

// =========================================================
// DATE PICKER
// =========================================================

class _DateButton extends StatelessWidget {
  final String label;

  final DateTime? date;

  final ScheduleEntry? entry;

  final ValueChanged<DateTime> onChanged;

  const _DateButton({
    required this.label,
    required this.date,
    required this.entry,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final lesson = entry;

    return OutlinedButton.icon(
      onPressed: lesson == null
          ? null
          : () async {
              final initialDate = _validInitialDate(lesson, date);

              final result = await showDatePicker(
                context: context,
                firstDate: _academicStart,
                lastDate: _academicEnd,
                initialDate: initialDate,
                selectableDayPredicate: (candidate) {
                  return _lessonOccursOn(lesson, candidate);
                },
                helpText: 'Select ${lesson.weekday} lesson date',
              );

              if (result != null) {
                onChanged(result);
              }
            },
      icon: const Icon(Icons.calendar_today),
      label: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          lesson == null
              ? 'Select lesson first'
              : date == null
              ? label
              : '$label: '
                    '${_dateText(date!)}',
        ),
      ),
    );
  }
}

class _NullableDropdown<T> extends StatelessWidget {
  final double width;

  final String label;

  final T? value;

  final List<MapEntry<T, String>> items;

  final ValueChanged<T?> onChanged;

  const _NullableDropdown({
    required this.width,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: DropdownButtonFormField<T?>(
        key: ValueKey('filter-$label-${value ?? 'all'}'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          DropdownMenuItem<T?>(value: null, child: const Text('All')),
          ...items.map((item) {
            return DropdownMenuItem<T?>(
              value: item.key,
              child: Text(item.value, overflow: TextOverflow.ellipsis),
            );
          }),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

// =========================================================
// HELPERS
// =========================================================

const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

final DateTime _academicStart = DateTime(2026, 9, 1);

final DateTime _academicEnd = DateTime(2027, 6, 30);

const Map<String, int> _weekdayNumbers = {
  'Monday': DateTime.monday,
  'Tuesday': DateTime.tuesday,
  'Wednesday': DateTime.wednesday,
  'Thursday': DateTime.thursday,
  'Friday': DateTime.friday,
  'Saturday': DateTime.saturday,
  'Sunday': DateTime.sunday,
};

String _entryLabel(ScheduleEntry entry) {
  return '${entry.course?.code ?? ''} · '
      '${entry.sessionTypeLabel} · '
      '${entry.weekday} '
      '${entry.startTime} · '
      '${entry.groupsLabel}';
}

String? _timeValidator(String? value) {
  final text = value?.trim() ?? '';

  if (!RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(text)) {
    return 'Use HH:MM';
  }

  return null;
}

String _dateText(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');

  final month = date.month.toString().padLeft(2, '0');

  return '$day.$month.${date.year}';
}

bool _lessonOccursOn(ScheduleEntry entry, DateTime candidate) {
  final weekday = _weekdayNumbers[entry.weekday];

  if (weekday == null) {
    return false;
  }

  if (candidate.weekday != weekday) {
    return false;
  }

  if (entry.weekType == 'all') {
    return true;
  }

  final normalized = DateTime(candidate.year, candidate.month, candidate.day);

  final start = DateTime(
    _academicStart.year,
    _academicStart.month,
    _academicStart.day,
  );

  final days = normalized.difference(start).inDays;

  final weekNumber = days < 0 ? 1 : (days ~/ 7) + 1;

  final weekType = weekNumber.isOdd ? 'odd' : 'even';

  return entry.weekType == weekType;
}

DateTime _validInitialDate(ScheduleEntry entry, DateTime? preferred) {
  if (preferred != null &&
      !_before(preferred, _academicStart) &&
      !_after(preferred, _academicEnd) &&
      _lessonOccursOn(entry, preferred)) {
    return preferred;
  }

  var candidate = DateTime.now();

  if (_before(candidate, _academicStart)) {
    candidate = _academicStart;
  }

  if (_after(candidate, _academicEnd)) {
    candidate = _academicStart;
  }

  while (!_after(candidate, _academicEnd)) {
    if (_lessonOccursOn(entry, candidate)) {
      return candidate;
    }

    candidate = candidate.add(const Duration(days: 1));
  }

  return _academicStart;
}

bool _before(DateTime a, DateTime b) {
  return DateTime(
    a.year,
    a.month,
    a.day,
  ).isBefore(DateTime(b.year, b.month, b.day));
}

bool _after(DateTime a, DateTime b) {
  return DateTime(
    a.year,
    a.month,
    a.day,
  ).isAfter(DateTime(b.year, b.month, b.day));
}

bool _sameDate(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

void _result(BuildContext context, String? error, String success) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(error ?? success)));
}

Future<bool> _confirm(
  BuildContext context,
  String title,
  String message,
) async {
  return await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Confirm'),
              ),
            ],
          );
        },
      ) ??
      false;
}
