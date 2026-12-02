import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/assignment_model.dart';
import '../models/course_model.dart';
import '../models/user_model.dart';
import '../widgets/assignment_card.dart';
import '../widgets/error_view.dart';

class CourseDetailsScreen extends StatelessWidget {
  final int id;

  const CourseDetailsScreen({super.key, required this.id});

  Future<void> _complete(BuildContext context, int assignmentId) async {
    final error = await context.read<AssignmentModel>().complete(assignmentId);

    if (!context.mounted) {
      return;
    }

    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final courseModel = context.watch<CourseModel>();

    final assignmentModel = context.watch<AssignmentModel>();

    final user = context.watch<UserModel>().user;

    if (courseModel.isLoading || assignmentModel.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Course details')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (courseModel.error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Course details')),
        body: ErrorView(
          message: courseModel.error!,
          onRetry: () {
            context.read<CourseModel>().load();
          },
        ),
      );
    }

    if (assignmentModel.error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Course details')),
        body: ErrorView(
          message: assignmentModel.error!,
          onRetry: () {
            context.read<AssignmentModel>().load();
          },
        ),
      );
    }

    final course = courseModel.byId(id);

    if (course == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Course details')),
        body: const Center(child: Text('Course does not exist.')),
      );
    }

    final assignments = assignmentModel.forCourse(course.id);

    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Course details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: colorScheme.primary,
                  child: Text(
                    course.name.substring(0, 1).toUpperCase(),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                const SizedBox(width: 16),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        course.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        '${course.weekday} · ${course.startTime}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          Text('Course information', style: theme.textTheme.titleLarge),

          const SizedBox(height: 12),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.person_outline,
                    label: 'Teacher',
                    value: course.teacher,
                  ),

                  const Divider(height: 24),

                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Room',
                    value: course.room,
                  ),

                  const Divider(height: 24),

                  _InfoRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Day',
                    value: course.weekday,
                  ),

                  const Divider(height: 24),

                  _InfoRow(
                    icon: Icons.schedule,
                    label: 'Time',
                    value: course.startTime,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 28),

          Row(
            children: [
              Expanded(
                child: Text('Assignments', style: theme.textTheme.titleLarge),
              ),

              Text(
                '${assignments.length}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          if (assignments.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Icon(
                      Icons.assignment_outlined,
                      color: colorScheme.onSurfaceVariant,
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: Text(
                        'No assignments for this course.',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...assignments.map(
              (assignment) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AssignmentCard(
                  assignment: assignment,
                  isCompleting: assignmentModel.isCompleting(assignment.id),
                  onComplete: user?.isStudent == true
                      ? () {
                          _complete(context, assignment.id);
                        }
                      : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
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
          width: 40,
          height: 40,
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
                value,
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
