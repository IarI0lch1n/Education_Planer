import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/auth_api.dart';
import '../domain/app_user.dart';
import '../models/assignment_model.dart';
import '../models/course_model.dart';
import '../models/schedule_model.dart';
import '../models/user_model.dart';
import '../widgets/error_view.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Log out?'),
          content: const Text('Are you sure you want to log out of EduPlan?'),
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
              child: const Text('Log out'),
            ),
          ],
        );
      },
    );

    if (ok != true || !context.mounted) {
      return;
    }

    await context.read<AuthApi>().logout();

    if (!context.mounted) {
      return;
    }

    context.read<UserModel>().clear();

    context.read<ScheduleModel>().clear();

    context.read<CourseModel>().clear();

    context.read<AssignmentModel>().clear();

    context.go('/login');
  }

  void _retry(AppUser? user) {
    context.read<UserModel>().load();

    context.read<CourseModel>().load();

    if (user?.isStudent == true) {
      context.read<AssignmentModel>().load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final userModel = context.watch<UserModel>();

    final user = userModel.user;

    if (userModel.isLoading && user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: ErrorView(
          message: userModel.error ?? 'Profile could not be loaded',
          onRetry: () {
            _retry(null);
          },
        ),
      );
    }

    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    final courseModel = context.watch<CourseModel>();

    final assignmentModel = context.watch<AssignmentModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            context.read<UserModel>().load(),
            context.read<CourseModel>().load(),
            if (user.isStudent) context.read<AssignmentModel>().load(),
          ]);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 42,
                    backgroundColor: colorScheme.onPrimary,
                    child: Text(
                      _initials(user.fullName),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  Text(
                    user.fullName,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    user.group?.name ?? user.roleLabel,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colorScheme.onPrimary,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    user.faculty,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onPrimary.withValues(alpha: 0.82),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Text(
              '${user.roleLabel} information',
              style: theme.textTheme.titleLarge,
            ),

            const SizedBox(height: 12),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _ProfileInfoRow(
                      icon: Icons.badge_outlined,
                      label: 'Name',
                      value: user.fullName,
                    ),

                    const Divider(height: 24),

                    _ProfileInfoRow(
                      icon: Icons.alternate_email,
                      label: 'E-mail',
                      value: user.email,
                    ),

                    const Divider(height: 24),

                    _ProfileInfoRow(
                      icon: Icons.verified_user_outlined,
                      label: 'Role',
                      value: user.roleLabel,
                    ),

                    if (user.group != null) ...[
                      const Divider(height: 24),
                      _ProfileInfoRow(
                        icon: Icons.groups_outlined,
                        label: 'Group',
                        value: user.group!.name,
                      ),
                    ],

                    const Divider(height: 24),

                    _ProfileInfoRow(
                      icon: Icons.account_balance_outlined,
                      label: 'Faculty',
                      value: user.faculty,
                    ),

                    const Divider(height: 24),

                    _ProfileInfoRow(
                      icon: Icons.school_outlined,
                      label: 'Department',
                      value: user.department,
                    ),
                  ],
                ),
              ),
            ),

            if (user.isStudent) ...[
              const SizedBox(height: 28),

              Text('Study overview', style: theme.textTheme.titleLarge),

              const SizedBox(height: 12),

              _studentOverview(courseModel, assignmentModel),
            ],

            if (user.isTeacher) ...[
              const SizedBox(height: 28),

              Text('Teaching overview', style: theme.textTheme.titleLarge),

              const SizedBox(height: 12),

              _teacherOverview(courseModel),
            ],

            const SizedBox(height: 28),

            FilledButton.tonalIcon(
              onPressed: () {
                _logout(context);
              },
              icon: const Icon(Icons.logout),
              label: const Text('Log out'),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _studentOverview(
    CourseModel courseModel,
    AssignmentModel assignmentModel,
  ) {
    if (courseModel.isLoading || assignmentModel.isLoading) {
      return const SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final error = courseModel.error ?? assignmentModel.error;

    if (error != null) {
      return SizedBox(
        height: 220,
        child: ErrorView(
          message: error,
          onRetry: () {
            _retry(context.read<UserModel>().user);
          },
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.menu_book_outlined,
                value: '${courseModel.courses.length}',
                label: 'Courses',
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: _StatCard(
                icon: Icons.assignment_outlined,
                value: '${assignmentModel.count}',
                label: 'Assignments',
              ),
            ),
          ],
        ),

        const SizedBox(height: 10),

        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.task_alt_outlined,
                value: '${assignmentModel.completedCount}',
                label: 'Completed',
              ),
            ),

            const SizedBox(width: 10),

            Expanded(
              child: _StatCard(
                icon: Icons.pending_actions_outlined,
                value:
                    '${assignmentModel.count - assignmentModel.completedCount}',
                label: 'Remaining',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _teacherOverview(CourseModel courseModel) {
    if (courseModel.isLoading) {
      return const SizedBox(
        height: 120,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (courseModel.error != null) {
      return SizedBox(
        height: 180,
        child: ErrorView(
          message: courseModel.error!,
          onRetry: () {
            context.read<CourseModel>().load();
          },
        ),
      );
    }

    return _StatCard(
      icon: Icons.menu_book_outlined,
      value: '${courseModel.courses.length}',
      label: 'Assigned courses',
    );
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) {
      return '?';
    }

    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }
}

class _ProfileInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: colorScheme.onSecondaryContainer),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 2),

              Text(
                value.isEmpty ? '—' : value,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
        child: Column(
          children: [
            Icon(icon, size: 30, color: colorScheme.primary),

            const SizedBox(height: 8),

            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 2),

            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
