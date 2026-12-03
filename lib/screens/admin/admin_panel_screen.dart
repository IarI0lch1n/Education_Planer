import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../data/auth_api.dart';
import '../../domain/academic_group.dart';
import '../../domain/student.dart';
import '../../domain/teacher.dart';
import '../../models/admin_model.dart';
import '../../models/assignment_model.dart';
import '../../models/course_model.dart';
import '../../models/schedule_model.dart';
import '../../models/user_model.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() {
    return _AdminPanelScreenState();
  }
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  int _selectedIndex = 0;

  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_loaded) {
      return;
    }

    _loaded = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      context.read<AdminModel>().loadAll();
    });
  }

  Future<void> _logout() async {
    await context.read<AuthApi>().logout();

    if (!mounted) {
      return;
    }

    context.read<AdminModel>().clear();
    context.read<UserModel>().clear();
    context.read<CourseModel>().clear();
    context.read<AssignmentModel>().clear();
    context.read<ScheduleModel>().clear();

    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>().user;

    final adminModel = context.watch<AdminModel>();

    if (user?.isAdmin != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('Administration')),
        body: const Center(child: Text('Administrator access required.')),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final extended = constraints.maxWidth >= 1150;

        return Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                NavigationRail(
                  extended: extended,
                  minExtendedWidth: 240,
                  selectedIndex: _selectedIndex,
                  labelType: extended
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.selected,
                  onDestinationSelected: (index) {
                    setState(() {
                      _selectedIndex = index;
                    });
                  },
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: extended
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.school,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                'EduPlan Admin',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ],
                          )
                        : Icon(
                            Icons.school,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                  ),
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.dashboard_outlined),
                      selectedIcon: Icon(Icons.dashboard),
                      label: Text('Overview'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.school_outlined),
                      selectedIcon: Icon(Icons.school),
                      label: Text('Students'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.person_outline),
                      selectedIcon: Icon(Icons.person),
                      label: Text('Teachers'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.groups_outlined),
                      selectedIcon: Icon(Icons.groups),
                      label: Text('Groups'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.menu_book_outlined),
                      selectedIcon: Icon(Icons.menu_book),
                      label: Text('Courses'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.calendar_month_outlined),
                      selectedIcon: Icon(Icons.calendar_month),
                      label: Text('Schedule'),
                    ),
                  ],
                ),

                const VerticalDivider(width: 1),

                Expanded(
                  child: Column(
                    children: [
                      _AdminHeader(
                        name: user!.fullName,
                        onRefresh: () {
                          adminModel.loadAll();
                        },
                        onLogout: _logout,
                      ),

                      const Divider(height: 1),

                      Expanded(child: _buildSection(adminModel)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSection(AdminModel model) {
    if (model.isLoading &&
        model.students.isEmpty &&
        model.teachers.isEmpty &&
        model.groups.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (model.error != null &&
        model.students.isEmpty &&
        model.teachers.isEmpty &&
        model.groups.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 16),
              Text(model.error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: model.loadAll,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return switch (_selectedIndex) {
      0 => const _OverviewView(),
      1 => const _StudentsView(),
      2 => const _TeachersView(),
      3 => const _GroupsView(),
      4 => const _ComingSoonView(
        icon: Icons.menu_book_outlined,
        title: 'Courses',
        text: 'Course management will be connected in the next step.',
      ),
      5 => const _ComingSoonView(
        icon: Icons.calendar_month_outlined,
        title: 'Schedule',
        text: 'Schedule management will be connected in the next step.',
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

// =========================================================
// HEADER
// =========================================================

class _AdminHeader extends StatelessWidget {
  final String name;

  final VoidCallback onRefresh;

  final Future<void> Function() onLogout;

  const _AdminHeader({
    required this.name,
    required this.onRefresh,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Administration',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 3),
                Text(name, style: Theme.of(context).textTheme.bodyMedium),
              ],
            ),
          ),

          IconButton(
            tooltip: 'Refresh',
            onPressed: onRefresh,
            icon: const Icon(Icons.refresh),
          ),

          const SizedBox(width: 8),

          OutlinedButton.icon(
            onPressed: () {
              onLogout();
            },
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
        ],
      ),
    );
  }
}

// =========================================================
// OVERVIEW
// =========================================================

class _OverviewView extends StatelessWidget {
  const _OverviewView();

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AdminModel>();

    return ListView(
      padding: const EdgeInsets.all(28),
      children: [
        Text('Overview', style: Theme.of(context).textTheme.headlineMedium),

        const SizedBox(height: 8),

        Text(
          'University data currently available in EduPlan.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),

        const SizedBox(height: 28),

        Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            _OverviewCard(
              icon: Icons.school_outlined,
              label: 'Students',
              value: '${model.students.length}',
            ),
            _OverviewCard(
              icon: Icons.person_outline,
              label: 'Teachers',
              value: '${model.teachers.length}',
            ),
            _OverviewCard(
              icon: Icons.groups_outlined,
              label: 'Groups',
              value: '${model.groups.length}',
            ),
          ],
        ),
      ],
    );
  }
}

class _OverviewCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _OverviewCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: 240,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: colorScheme.primary),
              ),

              const SizedBox(width: 16),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(label),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =========================================================
// STUDENTS
// =========================================================

class _StudentsView extends StatefulWidget {
  const _StudentsView();

  @override
  State<_StudentsView> createState() {
    return _StudentsViewState();
  }
}

class _StudentsViewState extends State<_StudentsView> {
  final _groupNumberController = TextEditingController();

  String _query = '';

  bool _filtersVisible = false;

  String? _faculty;

  String? _department;

  String? _groupType;

  int? _admissionYear;

  @override
  void dispose() {
    _groupNumberController.dispose();

    super.dispose();
  }

  int get _activeFilters {
    var total = 0;

    if (_faculty != null) {
      total++;
    }

    if (_department != null) {
      total++;
    }

    if (_groupType != null) {
      total++;
    }

    if (_admissionYear != null) {
      total++;
    }

    if (_groupNumberController.text.trim().isNotEmpty) {
      total++;
    }

    return total;
  }

  void _clearFilters() {
    setState(() {
      _faculty = null;
      _department = null;
      _groupType = null;
      _admissionYear = null;

      _groupNumberController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AdminModel>();

    final query = _query.trim().toLowerCase();

    final groupNumber = _groupNumberController.text.trim().toLowerCase();

    final faculties = _uniqueStrings(
      model.groups.map((group) => group.faculty),
    );

    final departments = _uniqueStrings(
      model.groups.map((group) => group.department),
    );

    final groupTypes = _uniqueStrings(
      model.groups.map((group) => _groupTypeFromName(group.name)),
    );

    // Important:
    // admission year belongs to the student,
    // not to the group.
    final admissionYears = _uniqueInts(
      model.students.map((student) => student.admissionYear).whereType<int>(),
    );

    final students = model.students.where((student) {
      final group = student.group;

      final matchesSearch =
          query.isEmpty ||
          student.fullName.toLowerCase().contains(query) ||
          student.email.toLowerCase().contains(query) ||
          (group?.name ?? '').toLowerCase().contains(query);

      final matchesFaculty = _faculty == null || student.faculty == _faculty;

      final matchesDepartment =
          _department == null || student.department == _department;

      final matchesGroup =
          _groupType == null ||
          _groupTypeFromName(group?.name ?? '') == _groupType;

      final matchesAdmission =
          _admissionYear == null || student.admissionYear == _admissionYear;

      final matchesGroupNumber =
          groupNumber.isEmpty ||
          _groupNumberFromName(group?.name ?? '').contains(groupNumber);

      return matchesSearch &&
          matchesFaculty &&
          matchesDepartment &&
          matchesGroup &&
          matchesAdmission &&
          matchesGroupNumber;
    }).toList();

    return _AdminListLayout(
      title: 'Students',
      subtitle: '${students.length} of ${model.students.length} students',
      buttonLabel: 'New student',
      buttonIcon: Icons.add,
      onAdd: model.groups.isEmpty
          ? null
          : () {
              showDialog<void>(
                context: context,
                builder: (_) {
                  return const _StudentDialog();
                },
              );
            },
      onSearch: (value) {
        setState(() {
          _query = value;
        });
      },
      filtersVisible: _filtersVisible,
      activeFilterCount: _activeFilters,
      onToggleFilters: () {
        setState(() {
          _filtersVisible = !_filtersVisible;
        });
      },
      filters: _FilterPanel(
        onClear: _clearFilters,
        children: [
          _StringFilter(
            label: 'Faculty',
            value: _faculty,
            values: faculties,
            onChanged: (value) {
              setState(() {
                _faculty = value;
              });
            },
          ),

          _StringFilter(
            label: 'Department',
            value: _department,
            values: departments,
            onChanged: (value) {
              setState(() {
                _department = value;
              });
            },
          ),

          _StringFilter(
            label: 'Group',
            value: _groupType,
            values: groupTypes,
            onChanged: (value) {
              setState(() {
                _groupType = value;
              });
            },
          ),

          _IntFilter(
            label: 'Admission year',
            value: _admissionYear,
            values: admissionYears,
            onChanged: (value) {
              setState(() {
                _admissionYear = value;
              });
            },
          ),

          SizedBox(
            width: 210,
            child: TextField(
              controller: _groupNumberController,
              decoration: const InputDecoration(
                labelText: 'Group number',
                prefixIcon: Icon(Icons.tag),
              ),
              onChanged: (_) {
                setState(() {});
              },
            ),
          ),
        ],
      ),
      child: Card(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Name')),
              DataColumn(label: Text('E-mail')),
              DataColumn(label: Text('Group')),
              DataColumn(label: Text('Admission')),
              DataColumn(label: Text('Faculty')),
              DataColumn(label: Text('Department')),
              DataColumn(label: Text('Actions')),
            ],
            rows: students.map((student) {
              return DataRow(
                cells: [
                  DataCell(Text(student.fullName)),
                  DataCell(Text(student.email)),
                  DataCell(Text(student.group?.name ?? '—')),
                  DataCell(
                    Text(
                      student.admissionYear == null
                          ? '—'
                          : '${student.admissionYear}',
                    ),
                  ),
                  DataCell(Text(student.faculty)),
                  DataCell(Text(student.department)),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit student',
                          onPressed: () {
                            showDialog<void>(
                              context: context,
                              builder: (_) {
                                return _StudentDialog(student: student);
                              },
                            );
                          },
                          icon: const Icon(Icons.edit_outlined),
                        ),

                        IconButton(
                          tooltip: 'Delete student',
                          color: Theme.of(context).colorScheme.error,
                          onPressed: () {
                            _deleteStudent(context, student);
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
    );
  }

  Future<void> _deleteStudent(BuildContext context, Student student) async {
    final confirmed = await _confirmDelete(
      context,
      title: 'Delete student?',
      message:
          'Delete ${student.fullName} (${student.email})?\n\n'
          'This operation cannot be undone.',
    );

    if (!confirmed || !context.mounted) {
      return;
    }

    final error = await context.read<AdminModel>().deleteStudent(student.id);

    if (!context.mounted) {
      return;
    }

    if (error != null) {
      _showError(context, error);

      return;
    }

    _showSuccess(context, 'Student deleted.');
  }
}

// =========================================================
// TEACHERS
// =========================================================

class _TeachersView extends StatefulWidget {
  const _TeachersView();

  @override
  State<_TeachersView> createState() {
    return _TeachersViewState();
  }
}

class _TeachersViewState extends State<_TeachersView> {
  String _query = '';

  bool _filtersVisible = false;

  String? _faculty;

  String? _department;

  int get _activeFilters {
    var total = 0;

    if (_faculty != null) {
      total++;
    }

    if (_department != null) {
      total++;
    }

    return total;
  }

  void _clearFilters() {
    setState(() {
      _faculty = null;
      _department = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AdminModel>();

    final query = _query.trim().toLowerCase();

    final faculties = _uniqueStrings(
      model.teachers.map((teacher) => teacher.faculty),
    );

    final departments = _uniqueStrings(
      model.teachers.map((teacher) => teacher.department),
    );

    final teachers = model.teachers.where((teacher) {
      final matchesSearch =
          query.isEmpty ||
          teacher.fullName.toLowerCase().contains(query) ||
          teacher.email.toLowerCase().contains(query);

      final matchesFaculty = _faculty == null || teacher.faculty == _faculty;

      final matchesDepartment =
          _department == null || teacher.department == _department;

      return matchesSearch && matchesFaculty && matchesDepartment;
    }).toList();

    return _AdminListLayout(
      title: 'Teachers',
      subtitle: '${teachers.length} of ${model.teachers.length} teachers',
      buttonLabel: 'New teacher',
      buttonIcon: Icons.add,
      onAdd: () {
        showDialog<void>(
          context: context,
          builder: (_) {
            return const _TeacherDialog();
          },
        );
      },
      onSearch: (value) {
        setState(() {
          _query = value;
        });
      },
      filtersVisible: _filtersVisible,
      activeFilterCount: _activeFilters,
      onToggleFilters: () {
        setState(() {
          _filtersVisible = !_filtersVisible;
        });
      },
      filters: _FilterPanel(
        onClear: _clearFilters,
        children: [
          _StringFilter(
            label: 'Faculty',
            value: _faculty,
            values: faculties,
            onChanged: (value) {
              setState(() {
                _faculty = value;
              });
            },
          ),

          _StringFilter(
            label: 'Department',
            value: _department,
            values: departments,
            onChanged: (value) {
              setState(() {
                _department = value;
              });
            },
          ),
        ],
      ),
      child: Card(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Name')),
              DataColumn(label: Text('E-mail')),
              DataColumn(label: Text('Faculty')),
              DataColumn(label: Text('Department')),
              DataColumn(label: Text('Actions')),
            ],
            rows: teachers.map((teacher) {
              return DataRow(
                cells: [
                  DataCell(Text(teacher.fullName)),
                  DataCell(Text(teacher.email)),
                  DataCell(Text(teacher.faculty)),
                  DataCell(Text(teacher.department)),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit teacher',
                          onPressed: () {
                            showDialog<void>(
                              context: context,
                              builder: (_) {
                                return _TeacherDialog(teacher: teacher);
                              },
                            );
                          },
                          icon: const Icon(Icons.edit_outlined),
                        ),

                        IconButton(
                          tooltip: 'Delete teacher',
                          color: Theme.of(context).colorScheme.error,
                          onPressed: () {
                            _deleteTeacher(context, teacher);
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
    );
  }

  Future<void> _deleteTeacher(BuildContext context, Teacher teacher) async {
    final confirmed = await _confirmDelete(
      context,
      title: 'Delete teacher?',
      message:
          'Delete ${teacher.fullName} (${teacher.email})?\n\n'
          'Teachers assigned to courses or assignments cannot be deleted.',
    );

    if (!confirmed || !context.mounted) {
      return;
    }

    final error = await context.read<AdminModel>().deleteTeacher(teacher.id);

    if (!context.mounted) {
      return;
    }

    if (error != null) {
      _showError(context, error);

      return;
    }

    _showSuccess(context, 'Teacher deleted.');
  }
}

// =========================================================
// GROUPS
// =========================================================

class _GroupsView extends StatefulWidget {
  const _GroupsView();

  @override
  State<_GroupsView> createState() {
    return _GroupsViewState();
  }
}

class _GroupsViewState extends State<_GroupsView> {
  final _groupNumberController = TextEditingController();

  String _query = '';

  bool _filtersVisible = false;

  String? _faculty;

  String? _department;

  String? _groupType;

  int? _admissionYear;

  @override
  void dispose() {
    _groupNumberController.dispose();

    super.dispose();
  }

  int get _activeFilters {
    var total = 0;

    if (_faculty != null) {
      total++;
    }

    if (_department != null) {
      total++;
    }

    if (_groupType != null) {
      total++;
    }

    if (_admissionYear != null) {
      total++;
    }

    if (_groupNumberController.text.trim().isNotEmpty) {
      total++;
    }

    return total;
  }

  void _clearFilters() {
    setState(() {
      _faculty = null;
      _department = null;
      _groupType = null;
      _admissionYear = null;

      _groupNumberController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<AdminModel>();

    final query = _query.trim().toLowerCase();

    final groupNumber = _groupNumberController.text.trim().toLowerCase();

    final faculties = _uniqueStrings(
      model.groups.map((group) => group.faculty),
    );

    final departments = _uniqueStrings(
      model.groups.map((group) => group.department),
    );

    final groupTypes = _uniqueStrings(
      model.groups.map((group) => _groupTypeFromName(group.name)),
    );

    final admissionYears = _uniqueInts(
      model.groups.map((group) => group.admissionYear).whereType<int>(),
    );

    final groups = model.groups.where((group) {
      final matchesSearch =
          query.isEmpty ||
          group.name.toLowerCase().contains(query) ||
          group.faculty.toLowerCase().contains(query) ||
          group.department.toLowerCase().contains(query);

      final matchesFaculty = _faculty == null || group.faculty == _faculty;

      final matchesDepartment =
          _department == null || group.department == _department;

      final matchesGroupType =
          _groupType == null || _groupTypeFromName(group.name) == _groupType;

      final matchesAdmission =
          _admissionYear == null || group.admissionYear == _admissionYear;

      final matchesNumber =
          groupNumber.isEmpty ||
          _groupNumberFromName(group.name).contains(groupNumber);

      return matchesSearch &&
          matchesFaculty &&
          matchesDepartment &&
          matchesGroupType &&
          matchesAdmission &&
          matchesNumber;
    }).toList();

    return _AdminListLayout(
      title: 'Groups',
      subtitle: '${groups.length} of ${model.groups.length} groups',
      buttonLabel: 'New group',
      buttonIcon: Icons.add,
      onAdd: () {
        showDialog<void>(
          context: context,
          builder: (_) {
            return const _GroupDialog();
          },
        );
      },
      onSearch: (value) {
        setState(() {
          _query = value;
        });
      },
      filtersVisible: _filtersVisible,
      activeFilterCount: _activeFilters,
      onToggleFilters: () {
        setState(() {
          _filtersVisible = !_filtersVisible;
        });
      },
      filters: _FilterPanel(
        onClear: _clearFilters,
        children: [
          _StringFilter(
            label: 'Faculty',
            value: _faculty,
            values: faculties,
            onChanged: (value) {
              setState(() {
                _faculty = value;
              });
            },
          ),

          _StringFilter(
            label: 'Department',
            value: _department,
            values: departments,
            onChanged: (value) {
              setState(() {
                _department = value;
              });
            },
          ),

          _StringFilter(
            label: 'Group',
            value: _groupType,
            values: groupTypes,
            onChanged: (value) {
              setState(() {
                _groupType = value;
              });
            },
          ),

          _IntFilter(
            label: 'Admission year',
            value: _admissionYear,
            values: admissionYears,
            onChanged: (value) {
              setState(() {
                _admissionYear = value;
              });
            },
          ),

          SizedBox(
            width: 210,
            child: TextField(
              controller: _groupNumberController,
              decoration: const InputDecoration(
                labelText: 'Group number',
                prefixIcon: Icon(Icons.tag),
              ),
              onChanged: (_) {
                setState(() {});
              },
            ),
          ),
        ],
      ),
      child: Card(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Group')),
              DataColumn(label: Text('Faculty')),
              DataColumn(label: Text('Department')),
              DataColumn(label: Text('Study year')),
              DataColumn(label: Text('Admission year')),
              DataColumn(label: Text('Actions')),
            ],
            rows: groups.map((group) {
              return DataRow(
                cells: [
                  DataCell(Text(group.name)),
                  DataCell(Text(group.faculty)),
                  DataCell(Text(group.department)),
                  DataCell(Text('${group.studyYear}')),
                  DataCell(
                    Text(
                      group.admissionYear == null
                          ? '—'
                          : '${group.admissionYear}',
                    ),
                  ),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit group',
                          onPressed: () {
                            showDialog<void>(
                              context: context,
                              builder: (_) {
                                return _GroupDialog(group: group);
                              },
                            );
                          },
                          icon: const Icon(Icons.edit_outlined),
                        ),

                        IconButton(
                          tooltip: 'Delete group',
                          color: Theme.of(context).colorScheme.error,
                          onPressed: () {
                            _deleteGroup(context, group);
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
    );
  }

  Future<void> _deleteGroup(BuildContext context, AcademicGroup group) async {
    final confirmed = await _confirmDelete(
      context,
      title: 'Delete group?',
      message:
          'Delete group ${group.name}?\n\n'
          'A group containing students or assigned to courses cannot be deleted.',
    );

    if (!confirmed || !context.mounted) {
      return;
    }

    final error = await context.read<AdminModel>().deleteGroup(group.id);

    if (!context.mounted) {
      return;
    }

    if (error != null) {
      _showError(context, error);

      return;
    }

    _showSuccess(context, 'Group deleted.');
  }
}

// =========================================================
// LIST LAYOUT
// =========================================================

class _AdminListLayout extends StatelessWidget {
  final String title;
  final String subtitle;

  final String buttonLabel;
  final IconData buttonIcon;

  final VoidCallback? onAdd;

  final ValueChanged<String>? onSearch;

  final bool filtersVisible;

  final int activeFilterCount;

  final VoidCallback? onToggleFilters;

  final Widget? filters;

  final Widget child;

  const _AdminListLayout({
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.buttonIcon,
    required this.onAdd,
    required this.child,
    this.onSearch,
    this.filtersVisible = false,
    this.activeFilterCount = 0,
    this.onToggleFilters,
    this.filters,
  });

  @override
  Widget build(BuildContext context) {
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
                    title,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle),
                ],
              ),
            ),

            FilledButton.icon(
              onPressed: onAdd,
              icon: Icon(buttonIcon),
              label: Text(buttonLabel),
            ),
          ],
        ),

        const SizedBox(height: 24),

        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (onSearch != null)
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: onSearch,
                ),
              ),

            if (onSearch != null && onToggleFilters != null)
              const SizedBox(width: 12),

            if (onToggleFilters != null)
              OutlinedButton.icon(
                onPressed: onToggleFilters,
                icon: const Icon(Icons.filter_list),
                label: Text(
                  activeFilterCount == 0
                      ? 'Filters'
                      : 'Filters ($activeFilterCount)',
                ),
              ),
          ],
        ),

        if (filtersVisible && filters != null) ...[
          const SizedBox(height: 14),
          filters!,
        ],

        const SizedBox(height: 20),

        child,
      ],
    );
  }
}

// =========================================================
// FILTERS
// =========================================================

class _FilterPanel extends StatelessWidget {
  final List<Widget> children;

  final VoidCallback onClear;

  const _FilterPanel({required this.children, required this.onClear});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.filter_alt_outlined, color: colorScheme.primary),

              const SizedBox(width: 8),

              Text('Filters', style: Theme.of(context).textTheme.titleMedium),

              const Spacer(),

              TextButton.icon(
                onPressed: onClear,
                icon: const Icon(Icons.clear_all),
                label: const Text('Clear filters'),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Wrap(spacing: 12, runSpacing: 12, children: children),
        ],
      ),
    );
  }
}

class _StringFilter extends StatelessWidget {
  final String label;

  final String? value;

  final List<String> values;

  final ValueChanged<String?> onChanged;

  const _StringFilter({
    required this.label,
    required this.value,
    required this.values,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 230,
      child: DropdownButtonFormField<String>(
        key: ValueKey('$label-$value'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: values.map((item) {
          return DropdownMenuItem<String>(
            value: item,
            child: Text(item, overflow: TextOverflow.ellipsis),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }
}

class _IntFilter extends StatelessWidget {
  final String label;

  final int? value;

  final List<int> values;

  final ValueChanged<int?> onChanged;

  const _IntFilter({
    required this.label,
    required this.value,
    required this.values,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 200,
      child: DropdownButtonFormField<int>(
        key: ValueKey('$label-$value'),
        initialValue: value,
        decoration: InputDecoration(labelText: label),
        items: values.map((item) {
          return DropdownMenuItem<int>(value: item, child: Text('$item'));
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }
}

// =========================================================
// STUDENT DIALOG
// =========================================================

class _StudentDialog extends StatefulWidget {
  final Student? student;

  const _StudentDialog({this.student});

  @override
  State<_StudentDialog> createState() {
    return _StudentDialogState();
  }
}

class _StudentDialogState extends State<_StudentDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;

  late final TextEditingController _emailController;

  final _passwordController = TextEditingController();

  String? _groupType;

  String? _groupNumber;

  late int _admissionYear;

  bool _saving = false;

  String? _error;

  bool get _editing => widget.student != null;

  @override
  void initState() {
    super.initState();

    final student = widget.student;

    _nameController = TextEditingController(text: student?.fullName ?? '');

    _emailController = TextEditingController(text: student?.email ?? '');

    final currentGroup = student?.group;

    if (currentGroup != null) {
      _groupType = _groupTypeFromName(currentGroup.name);

      _groupNumber = _groupNumberFromName(currentGroup.name);
    }

    _admissionYear =
        student?.admissionYear ??
        currentGroup?.admissionYear ??
        DateTime.now().year;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();

    super.dispose();
  }

  AcademicGroup? _selectedGroup(List<AcademicGroup> groups) {
    if (_groupType == null || _groupNumber == null) {
      return null;
    }

    for (final group in groups) {
      final type = _groupTypeFromName(group.name);

      final number = _groupNumberFromName(group.name);

      if (type == _groupType && number == _groupNumber) {
        return group;
      }
    }

    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final groups = context.read<AdminModel>().groups;

    final selectedGroup = _selectedGroup(groups);

    if (selectedGroup == null) {
      setState(() {
        _error = 'Selected group does not exist.';
      });

      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final model = context.read<AdminModel>();

    final error = _editing
        ? await model.updateStudent(
            id: widget.student!.id,
            fullName: _nameController.text.trim(),
            email: _emailController.text.trim(),
            groupId: selectedGroup.id,
            admissionYear: _admissionYear,
            password: _passwordController.text.trim().isEmpty
                ? null
                : _passwordController.text,
          )
        : await model.createStudent(
            fullName: _nameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
            groupId: selectedGroup.id,
            admissionYear: _admissionYear,
          );

    if (!mounted) {
      return;
    }

    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });

      return;
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final groups = context.watch<AdminModel>().groups;

    final groupTypes = _uniqueStrings(
      groups.map((group) => _groupTypeFromName(group.name)),
    );

    final groupNumbers = _groupType == null
        ? <String>[]
        : _uniqueStrings(
            groups
                .where((group) => _groupTypeFromName(group.name) == _groupType)
                .map((group) => _groupNumberFromName(group.name)),
          );

    final selectedGroup = _selectedGroup(groups);

    final currentYear = DateTime.now().year;

    final admissionYears = List<int>.generate(
      20,
      (index) => currentYear - index,
    );

    if (!admissionYears.contains(_admissionYear)) {
      admissionYears.add(_admissionYear);

      admissionYears.sort((a, b) => b.compareTo(a));
    }

    return AlertDialog(
      title: Text(_editing ? 'Edit student' : 'New student'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Full name',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Full name is required';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 14),

                TextFormField(
                  controller: _emailController,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'E-mail',
                    prefixIcon: Icon(Icons.alternate_email),
                  ),
                  validator: (value) {
                    final email = value?.trim() ?? '';

                    if (email.isEmpty || !email.contains('@')) {
                      return 'Enter a valid e-mail';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 14),

                TextFormField(
                  controller: _passwordController,
                  enabled: !_saving,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: _editing
                        ? 'New password (optional)'
                        : 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                  ),
                  validator: (value) {
                    if (!_editing && (value == null || value.isEmpty)) {
                      return 'Password is required';
                    }

                    if (value != null && value.isNotEmpty && value.length < 6) {
                      return 'Minimum 6 characters';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 14),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _groupType,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Group',
                          prefixIcon: Icon(Icons.groups_outlined),
                        ),
                        items: groupTypes.map((type) {
                          return DropdownMenuItem<String>(
                            value: type,
                            child: Text(type),
                          );
                        }).toList(),
                        onChanged: _saving
                            ? null
                            : (value) {
                                setState(() {
                                  if (_groupType != value) {
                                    _groupNumber = null;
                                  }

                                  _groupType = value;
                                });
                              },
                        validator: (value) {
                          if (value == null) {
                            return 'Group is required';
                          }

                          return null;
                        },
                      ),
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: DropdownButtonFormField<String>(
                        key: ValueKey('$_groupType-$_groupNumber'),
                        initialValue: groupNumbers.contains(_groupNumber)
                            ? _groupNumber
                            : null,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Group number',
                          prefixIcon: Icon(Icons.tag),
                        ),
                        items: groupNumbers.map((number) {
                          return DropdownMenuItem<String>(
                            value: number,
                            child: Text(number),
                          );
                        }).toList(),
                        onChanged: _saving || _groupType == null
                            ? null
                            : (value) {
                                setState(() {
                                  _groupNumber = value;

                                  final group = _selectedGroup(groups);

                                  // For a new student we use the
                                  // group's cohort year as a useful
                                  // default, but the administrator
                                  // can change it independently.
                                  if (!_editing &&
                                      group?.admissionYear != null) {
                                    _admissionYear = group!.admissionYear!;
                                  }
                                });
                              },
                        validator: (value) {
                          if (value == null) {
                            return 'Group number is required';
                          }

                          return null;
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                DropdownButtonFormField<int>(
                  initialValue: _admissionYear,
                  decoration: const InputDecoration(
                    labelText: 'Student admission year',
                    prefixIcon: Icon(Icons.calendar_month_outlined),
                  ),
                  items: admissionYears.map((year) {
                    return DropdownMenuItem<int>(
                      value: year,
                      child: Text('$year'),
                    );
                  }).toList(),
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value == null) {
                            return;
                          }

                          setState(() {
                            _admissionYear = value;
                          });
                        },
                ),

                if (selectedGroup != null) ...[
                  const SizedBox(height: 14),

                  _InfoBox(
                    text:
                        'Selected group: ${selectedGroup.name}\n'
                        '${selectedGroup.faculty} · '
                        '${selectedGroup.department}\n'
                        'Group admission year: '
                        '${selectedGroup.admissionYear ?? '—'}\n'
                        'Student admission year: $_admissionYear',
                  ),
                ],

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
          onPressed: _saving
              ? null
              : () {
                  Navigator.pop(context);
                },
          child: const Text('Cancel'),
        ),

        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}

// =========================================================
// TEACHER DIALOG
// =========================================================

class _TeacherDialog extends StatefulWidget {
  final Teacher? teacher;

  const _TeacherDialog({this.teacher});

  @override
  State<_TeacherDialog> createState() {
    return _TeacherDialogState();
  }
}

class _TeacherDialogState extends State<_TeacherDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;

  late final TextEditingController _emailController;

  late final TextEditingController _facultyController;

  late final TextEditingController _departmentController;

  final _passwordController = TextEditingController();

  bool _saving = false;

  String? _error;

  bool get _editing => widget.teacher != null;

  @override
  void initState() {
    super.initState();

    final teacher = widget.teacher;

    _nameController = TextEditingController(text: teacher?.fullName ?? '');

    _emailController = TextEditingController(text: teacher?.email ?? '');

    _facultyController = TextEditingController(
      text: teacher?.faculty ?? 'FCIM',
    );

    _departmentController = TextEditingController(
      text: teacher?.department ?? 'Software Engineering and Automation',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _facultyController.dispose();
    _departmentController.dispose();
    _passwordController.dispose();

    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final model = context.read<AdminModel>();

    final error = _editing
        ? await model.updateTeacher(
            id: widget.teacher!.id,
            fullName: _nameController.text.trim(),
            email: _emailController.text.trim(),
            faculty: _facultyController.text.trim(),
            department: _departmentController.text.trim(),
            password: _passwordController.text.isEmpty
                ? null
                : _passwordController.text,
          )
        : await model.createTeacher(
            fullName: _nameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
            faculty: _facultyController.text.trim(),
            department: _departmentController.text.trim(),
          );

    if (!mounted) {
      return;
    }

    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });

      return;
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_editing ? 'Edit teacher' : 'New teacher'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _requiredField(
                  _nameController,
                  'Full name',
                  Icons.badge_outlined,
                ),

                const SizedBox(height: 14),

                _requiredField(
                  _emailController,
                  'E-mail',
                  Icons.alternate_email,
                  email: true,
                ),

                const SizedBox(height: 14),

                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  enabled: !_saving,
                  decoration: InputDecoration(
                    labelText: _editing
                        ? 'New password (optional)'
                        : 'Password',
                    prefixIcon: const Icon(Icons.lock_outline),
                  ),
                  validator: (value) {
                    if (!_editing && (value == null || value.isEmpty)) {
                      return 'Password is required';
                    }

                    if (value != null && value.isNotEmpty && value.length < 6) {
                      return 'Minimum 6 characters';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 14),

                _requiredField(
                  _facultyController,
                  'Faculty',
                  Icons.account_balance_outlined,
                ),

                const SizedBox(height: 14),

                _requiredField(
                  _departmentController,
                  'Department',
                  Icons.school_outlined,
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
          onPressed: _saving
              ? null
              : () {
                  Navigator.pop(context);
                },
          child: const Text('Cancel'),
        ),

        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }

  Widget _requiredField(
    TextEditingController controller,
    String label,
    IconData icon, {
    bool email = false,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_saving,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      validator: (value) {
        final text = value?.trim() ?? '';

        if (text.isEmpty) {
          return '$label is required';
        }

        if (email && !text.contains('@')) {
          return 'Enter a valid e-mail';
        }

        return null;
      },
    );
  }
}

// =========================================================
// GROUP DIALOG
// =========================================================

class _GroupDialog extends StatefulWidget {
  final AcademicGroup? group;

  const _GroupDialog({this.group});

  @override
  State<_GroupDialog> createState() {
    return _GroupDialogState();
  }
}

class _GroupDialogState extends State<_GroupDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;

  late final TextEditingController _facultyController;

  late final TextEditingController _departmentController;

  late int _studyYear;

  late int _admissionYear;

  bool _saving = false;

  String? _error;

  bool get _editing => widget.group != null;

  @override
  void initState() {
    super.initState();

    final group = widget.group;

    _nameController = TextEditingController(text: group?.name ?? '');

    _facultyController = TextEditingController(text: group?.faculty ?? 'FCIM');

    _departmentController = TextEditingController(
      text: group?.department ?? 'Software Engineering and Automation',
    );

    _studyYear = group?.studyYear ?? 1;

    _admissionYear =
        group?.admissionYear ?? (DateTime.now().year - _studyYear + 1);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _facultyController.dispose();
    _departmentController.dispose();

    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final model = context.read<AdminModel>();

    final error = _editing
        ? await model.updateGroup(
            id: widget.group!.id,
            name: _nameController.text.trim(),
            faculty: _facultyController.text.trim(),
            department: _departmentController.text.trim(),
            studyYear: _studyYear,
            admissionYear: _admissionYear,
          )
        : await model.createGroup(
            name: _nameController.text.trim(),
            faculty: _facultyController.text.trim(),
            department: _departmentController.text.trim(),
            studyYear: _studyYear,
            admissionYear: _admissionYear,
          );

    if (!mounted) {
      return;
    }

    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });

      return;
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final currentYear = DateTime.now().year;

    final admissionYears = List<int>.generate(
      10,
      (index) => currentYear - index,
    );

    if (!admissionYears.contains(_admissionYear)) {
      admissionYears.add(_admissionYear);

      admissionYears.sort((a, b) => b.compareTo(a));
    }

    return AlertDialog(
      title: Text(_editing ? 'Edit group' : 'New group'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(_nameController, 'Group name', Icons.groups_outlined),

                const SizedBox(height: 14),

                _field(
                  _facultyController,
                  'Faculty',
                  Icons.account_balance_outlined,
                ),

                const SizedBox(height: 14),

                _field(
                  _departmentController,
                  'Department',
                  Icons.school_outlined,
                ),

                const SizedBox(height: 14),

                DropdownButtonFormField<int>(
                  initialValue: _studyYear,
                  decoration: const InputDecoration(
                    labelText: 'Study year',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  items: List.generate(6, (index) {
                    final year = index + 1;

                    return DropdownMenuItem<int>(
                      value: year,
                      child: Text('Year $year'),
                    );
                  }),
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value == null) {
                            return;
                          }

                          setState(() {
                            _studyYear = value;

                            if (!_editing ||
                                widget.group?.admissionYear == null) {
                              _admissionYear = DateTime.now().year - value + 1;
                            }
                          });
                        },
                ),

                const SizedBox(height: 14),

                DropdownButtonFormField<int>(
                  initialValue: _admissionYear,
                  decoration: const InputDecoration(
                    labelText: 'Group admission year',
                    prefixIcon: Icon(Icons.school_outlined),
                  ),
                  items: admissionYears.map((year) {
                    return DropdownMenuItem<int>(
                      value: year,
                      child: Text('$year'),
                    );
                  }).toList(),
                  onChanged: _saving
                      ? null
                      : (value) {
                          if (value == null) {
                            return;
                          }

                          setState(() {
                            _admissionYear = value;
                          });
                        },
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
          onPressed: _saving
              ? null
              : () {
                  Navigator.pop(context);
                },
          child: const Text('Cancel'),
        ),

        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }

  Widget _field(TextEditingController controller, String label, IconData icon) {
    return TextFormField(
      controller: controller,
      enabled: !_saving,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return '$label is required';
        }

        return null;
      },
    );
  }
}

// =========================================================
// COMMON
// =========================================================

class _InfoBox extends StatelessWidget {
  final String text;

  const _InfoBox({required this.text});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text),
    );
  }
}

class _ComingSoonView extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _ComingSoonView({
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 52,
                color: Theme.of(context).colorScheme.primary,
              ),

              const SizedBox(height: 16),

              Text(title, style: Theme.of(context).textTheme.headlineSmall),

              const SizedBox(height: 8),

              Text(text),
            ],
          ),
        ),
      ),
    );
  }
}

Future<bool> _confirmDelete(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final colorScheme = Theme.of(dialogContext).colorScheme;

      return AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: colorScheme.error),

            const SizedBox(width: 10),

            Expanded(child: Text(title)),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancel'),
          ),

          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete'),
          ),
        ],
      );
    },
  );

  return result ?? false;
}

void _showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

void _showSuccess(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

List<String> _uniqueStrings(Iterable<String> values) {
  final result = values
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toSet()
      .toList();

  result.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

  return result;
}

List<int> _uniqueInts(Iterable<int> values) {
  final result = values.toSet().toList();

  result.sort((a, b) => b.compareTo(a));

  return result;
}

String _groupTypeFromName(String name) {
  final value = name.trim();

  if (value.isEmpty) {
    return '';
  }

  final separator = value.indexOf('-');

  if (separator == -1) {
    return value;
  }

  return value.substring(0, separator).trim();
}

String _groupNumberFromName(String name) {
  final value = name.trim();

  if (value.isEmpty) {
    return '';
  }

  final separator = value.indexOf('-');

  if (separator == -1 || separator == value.length - 1) {
    return value;
  }

  return value.substring(separator + 1).trim();
}
