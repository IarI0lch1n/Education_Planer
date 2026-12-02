import 'package:flutter/material.dart';

import '../domain/assignment.dart';

class AssignmentCard extends StatelessWidget {
  final Assignment assignment;

  final String? courseName;

  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onComplete;

  final bool isCompleting;

  const AssignmentCard({
    super.key,
    required this.assignment,
    this.courseName,
    this.onTap,
    this.onDelete,
    this.onComplete,
    this.isCompleting = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      assignment.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  _StatusChip(assignment: assignment),

                  if (onDelete != null) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Delete assignment',
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ],
              ),

              if (courseName != null) ...[
                const SizedBox(height: 12),
                _InfoLine(icon: Icons.menu_book_outlined, text: courseName!),
              ],

              if (assignment.description.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(assignment.description, style: theme.textTheme.bodyMedium),
              ],

              const SizedBox(height: 14),

              _InfoLine(
                icon: Icons.event_outlined,
                text: 'Deadline: ${_formatDateTime(assignment.deadline)}',
              ),

              const SizedBox(height: 7),

              _InfoLine(
                icon: Icons.flag_outlined,
                text: 'Priority: ${assignment.priority}',
              ),

              if (assignment.completedAt != null) ...[
                const SizedBox(height: 7),
                _InfoLine(
                  icon: Icons.task_alt,
                  text:
                      'Completed: ${_formatDateTime(assignment.completedAt!)}',
                ),
              ],

              if (assignment.isTeacherAssignment) ...[
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Student completion',
                        style: theme.textTheme.labelLarge,
                      ),
                    ),
                    Text(
                      '${assignment.recipientCompletedCount}'
                      ' / '
                      '${assignment.recipientCount}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                LinearProgressIndicator(
                  value: assignment.completionProgress,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(10),
                ),

                if (onTap != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        'View students',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.chevron_right, color: colorScheme.primary),
                    ],
                  ),
                ],
              ],

              if (onComplete != null) ...[
                const SizedBox(height: 16),

                if (assignment.isCompleted)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle,
                          size: 20,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Completed',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: isCompleting ? null : onComplete,
                      icon: isCompleting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.task_alt),
                      label: Text(
                        isCompleting ? 'Saving...' : 'Mark as completed',
                      ),
                    ),
                  ),
              ],
            ],
          ),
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

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    final dateText =
        '${months[date.month - 1]} '
        '${date.day}, ${date.year}';

    if (!value.contains('T')) {
      return dateText;
    }

    final hour = date.hour.toString().padLeft(2, '0');

    final minute = date.minute.toString().padLeft(2, '0');

    return '$dateText · $hour:$minute';
  }
}

class _StatusChip extends StatelessWidget {
  final Assignment assignment;

  const _StatusChip({required this.assignment});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    final completed = assignment.isCompleted;

    String text;

    if (assignment.isTeacherAssignment) {
      text = completed
          ? 'Completed'
          : '${assignment.recipientCompletedCount}'
                '/${assignment.recipientCount} done';
    } else {
      text = completed ? 'Completed' : 'Pending';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: completed
            ? colorScheme.primaryContainer
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            completed ? Icons.check_circle : Icons.schedule_outlined,
            size: 14,
            color: completed
                ? colorScheme.primary
                : colorScheme.onSurfaceVariant,
          ),

          const SizedBox(width: 5),

          Text(
            text,
            style: theme.textTheme.labelMedium?.copyWith(
              color: completed
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),

        const SizedBox(width: 7),

        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
