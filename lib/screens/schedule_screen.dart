import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../domain/schedule_entry.dart';
import '../models/schedule_model.dart';
import '../models/user_model.dart';
import '../widgets/error_view.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  static const weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  @override
  Widget build(BuildContext context) {
    final model = context.watch<ScheduleModel>();

    final user = context.watch<UserModel>().user;

    return Scaffold(
      appBar: AppBar(title: const Text('Schedule')),
      body: _buildBody(context, model, user?.roleLabel),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ScheduleModel model,
    String? roleLabel,
  ) {
    final week = model.currentWeek;

    if (model.isLoading && week == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (model.error != null && week == null) {
      return ErrorView(
        message: model.error!,
        onRetry: () {
          context.read<ScheduleModel>().loadCurrent();
        },
      );
    }

    if (week == null) {
      return const Center(child: Text('Schedule is not available.'));
    }

    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    final groupLabel =
        week.group?.name ??
        (roleLabel == 'Teacher'
            ? 'Teacher schedule'
            : roleLabel == 'Administrator'
            ? 'University schedule'
            : 'Current schedule');

    return RefreshIndicator(
      onRefresh: () {
        return context.read<ScheduleModel>().loadCurrent();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.calendar_month,
                    color: colorScheme.onPrimary,
                  ),
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        groupLabel,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        '${week.weekLabel} · ${_formatDate(week.date)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    week.isOdd ? 'ODD' : 'EVEN',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          if (model.entries.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: Text('No classes scheduled for this week.')),
            ),

          ...weekdays.map(
            (weekday) =>
                _DaySection(weekday: weekday, entries: model.forDay(weekday)),
          ),

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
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

    return '${months[date.month - 1]} '
        '${date.day}, '
        '${date.year}';
  }
}

class _DaySection extends StatelessWidget {
  final String weekday;

  final List<ScheduleEntry> entries;

  const _DaySection({required this.weekday, required this.entries});

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(weekday, style: Theme.of(context).textTheme.titleLarge),

          const SizedBox(height: 10),

          ...entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ScheduleCard(entry: entry),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  final ScheduleEntry entry;

  const _ScheduleCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    final course = entry.course;

    final teacher = entry.teacher;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: course == null
            ? null
            : () {
                context.push('/schedule/course/${course.id}');
              },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 74,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      entry.startTime,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      entry.endTime,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (course?.code.isNotEmpty == true)
                      Text(
                        course!.code,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                    Text(
                      course?.name ?? 'Unknown course',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    _ScheduleDetail(
                      icon: Icons.person_outline,
                      text: teacher?.name ?? 'Teacher not assigned',
                    ),

                    const SizedBox(height: 5),

                    _ScheduleDetail(
                      icon: Icons.meeting_room_outlined,
                      text: 'Room ${entry.room}',
                    ),

                    if (entry.group != null) ...[
                      const SizedBox(height: 5),
                      _ScheduleDetail(
                        icon: Icons.groups_outlined,
                        text: entry.group!.name,
                      ),
                    ],
                  ],
                ),
              ),

              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScheduleDetail extends StatelessWidget {
  final IconData icon;
  final String text;

  const _ScheduleDetail({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(icon, size: 17, color: colorScheme.onSurfaceVariant),

        const SizedBox(width: 6),

        Expanded(
          child: Text(
            text,
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
