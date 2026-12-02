import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/assignment.dart';
import '../models/assignment_model.dart';
import '../models/course_model.dart';
import '../models/user_model.dart';

class AssignmentDetailsScreen extends StatelessWidget {
  final int id;

  const AssignmentDetailsScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>().user;

    final assignmentModel = context.watch<AssignmentModel>();

    final courseModel = context.watch<CourseModel>();

    if (user?.isTeacher != true) {
      return Scaffold(
        appBar: AppBar(title: const Text('Assignment details')),
        body: const Center(child: Text('Teacher access required.')),
      );
    }

    final assignment = assignmentModel.byId(id);

    if (assignment == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Assignment details')),
        body: const Center(child: Text('Assignment not found.')),
      );
    }

    final course = courseModel.byId(assignment.courseId);

    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Assignment details')),
      body: RefreshIndicator(
        onRefresh: () async {
          await context.read<AssignmentModel>().load();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(assignment.title, style: theme.textTheme.headlineSmall),

                  const SizedBox(height: 8),

                  Text(
                    course?.name ?? 'Unknown course',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colorScheme.primary,
                    ),
                  ),

                  if (assignment.description.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Text(assignment.description),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 20),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.event_outlined),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Deadline',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        Text(
                          _formatDateTime(assignment.deadline),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),

                    const Divider(height: 26),

                    Row(
                      children: [
                        const Icon(Icons.flag_outlined),
                        const SizedBox(width: 10),
                        const Expanded(child: Text('Priority')),
                        Text(
                          assignment.priority,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            Text('Completion', style: theme.textTheme.titleLarge),

            const SizedBox(height: 12),

            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${assignment.recipientCompletedCount} completed',
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        Text(
                          '${assignment.recipientCompletedCount}'
                          ' / '
                          '${assignment.recipientCount}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    LinearProgressIndicator(
                      value: assignment.completionProgress,
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            Text('Students', style: theme.textTheme.titleLarge),

            const SizedBox(height: 12),

            if (assignment.recipients.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('No recipients.'),
                ),
              )
            else
              ...assignment.recipients.map((recipient) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _RecipientCard(recipient: recipient),
                );
              }),
          ],
        ),
      ),
    );
  }

  static String _formatDateTime(String value) {
    final parsed = DateTime.tryParse(value);

    if (parsed == null) {
      return value;
    }

    final date = parsed.isUtc ? parsed.toLocal() : parsed;

    final day = date.day.toString().padLeft(2, '0');

    final month = date.month.toString().padLeft(2, '0');

    final hour = date.hour.toString().padLeft(2, '0');

    final minute = date.minute.toString().padLeft(2, '0');

    return '$day.$month.${date.year} '
        '$hour:$minute';
  }
}

class _RecipientCard extends StatelessWidget {
  final AssignmentRecipient recipient;

  const _RecipientCard({required this.recipient});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: recipient.isCompleted
                  ? colorScheme.primaryContainer
                  : colorScheme.surfaceContainerHighest,
              child: Icon(
                recipient.isCompleted ? Icons.check : Icons.person_outline,
                color: recipient.isCompleted
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
            ),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(recipient.fullName, style: theme.textTheme.titleMedium),

                  const SizedBox(height: 2),

                  Text(
                    recipient.email,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),

                  if (recipient.groupName != null)
                    Text(
                      recipient.groupName!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),

                  if (recipient.completedAt != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Completed '
                      '${AssignmentDetailsScreen._formatDateTime(recipient.completedAt!)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(width: 8),

            Chip(
              avatar: Icon(
                recipient.isCompleted ? Icons.check_circle : Icons.schedule,
                size: 17,
              ),
              label: Text(recipient.isCompleted ? 'Completed' : 'Pending'),
            ),
          ],
        ),
      ),
    );
  }
}
