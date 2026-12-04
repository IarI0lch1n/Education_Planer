import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../domain/schedule_entry.dart';
import '../models/schedule_model.dart';
import '../models/theme_model.dart';
import '../models/user_model.dart';
import '../widgets/error_view.dart';

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() {
    return _ScheduleScreenState();
  }
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  static const weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  static const filterDays = ['All', ...weekdays];

  String _selectedDay = 'All';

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
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.calendar_month_outlined, size: 48),

            const SizedBox(height: 12),

            const Text('Schedule is not available.'),

            const SizedBox(height: 16),

            FilledButton.icon(
              onPressed: () {
                context.read<ScheduleModel>().loadCurrent();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh'),
            ),
          ],
        ),
      );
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

    final visibleDays = _selectedDay == 'All' ? weekdays : [_selectedDay];

    final filteredEntries = _selectedDay == 'All'
        ? model.entries
        : model.forDay(_selectedDay);

    return RefreshIndicator(
      onRefresh: () {
        return context.read<ScheduleModel>().loadCurrent();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          // ===================================================
          // WEEK HEADER
          // ===================================================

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
                        '${week.weekLabel} · '
                        '${_formatDate(week.date)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 10),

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

          const SizedBox(height: 18),

          // ===================================================
          // DAY FILTER
          // ===================================================
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: filterDays.map((day) {
                final selected = day == _selectedDay;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(day),
                    selected: selected,
                    showCheckmark: selected,
                    onSelected: (_) {
                      setState(() {
                        _selectedDay = day;
                      });
                    },
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 22),

          // ===================================================
          // EMPTY
          // ===================================================
          if (filteredEntries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Column(
                children: [
                  Icon(
                    Icons.event_busy_outlined,
                    size: 42,
                    color: colorScheme.onSurfaceVariant,
                  ),

                  const SizedBox(height: 12),

                  Text(
                    _selectedDay == 'All'
                        ? 'No classes scheduled '
                              'for this week.'
                        : 'No classes scheduled '
                              'for $_selectedDay.',
                    style: theme.textTheme.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),

          // ===================================================
          // DAYS
          // ===================================================
          ...visibleDays.map((weekday) {
            return _DaySection(
              weekday: weekday,
              entries: model.forDay(weekday),
            );
          }),

          const SizedBox(height: 24),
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

// =========================================================
// DAY
// =========================================================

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
          Text(
            weekday,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 10),

          ...entries.map((entry) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ScheduleCard(entry: entry),
            );
          }),
        ],
      ),
    );
  }
}

// =========================================================
// SCHEDULE CARD
// =========================================================

class _ScheduleCard extends StatelessWidget {
  final ScheduleEntry entry;

  const _ScheduleCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    final themeModel = context.watch<ThemeModel>();

    final sessionColor = themeModel.sessionColor(
      entry.sessionType,
      theme.brightness,
    );

    final foreground = themeModel.sessionForeground(
      entry.sessionType,
      theme.brightness,
    );

    final course = entry.course;

    final teacher = entry.teacher;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: course == null
            ? null
            : () {
                context.push(
                  '/schedule/course/'
                  '${course.id}',
                );
              },
        child: Container(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: sessionColor, width: 6)),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 74,
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 4,
                ),
                decoration: BoxDecoration(
                  color: sessionColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      entry.startTime,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 2),

                    Text(
                      entry.endTime,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: foreground.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _TypeBadge(
                          text: entry.sessionTypeLabel,
                          color: sessionColor,
                          foreground: foreground,
                        ),

                        if (entry.isReplacement)
                          _ReplacementBadge(
                            isSwap: entry.replacementKind == 'swap',
                          ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    if (course?.code.isNotEmpty == true)
                      Text(
                        course!.code,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: sessionColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                    const SizedBox(height: 2),

                    Text(
                      course?.name ?? 'Unknown course',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    _ScheduleDetail(
                      icon: Icons.person_outline,
                      text: teacher?.name ?? 'Teacher not assigned',
                    ),

                    const SizedBox(height: 5),

                    _ScheduleDetail(
                      icon: Icons.meeting_room_outlined,
                      text: 'Room ${entry.room}',
                    ),

                    if (entry.groupsLabel.isNotEmpty) ...[
                      const SizedBox(height: 5),

                      _ScheduleDetail(
                        icon: Icons.groups_outlined,
                        text: entry.groupsLabel,
                      ),
                    ],

                    if (entry.isReplacement &&
                        entry.replacementReason.isNotEmpty) ...[
                      const SizedBox(height: 10),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: colorScheme.tertiaryContainer.withValues(
                            alpha: 0.60,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              entry.replacementKind == 'swap'
                                  ? Icons.swap_horiz
                                  : Icons.published_with_changes,
                              size: 18,
                              color: colorScheme.onTertiaryContainer,
                            ),

                            const SizedBox(width: 7),

                            Expanded(
                              child: Text(
                                entry.replacementReason,
                                style: TextStyle(
                                  color: colorScheme.onTertiaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(width: 4),

              Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

// =========================================================
// TYPE BADGE
// =========================================================

class _TypeBadge extends StatelessWidget {
  final String text;
  final Color color;
  final Color foreground;

  const _TypeBadge({
    required this.text,
    required this.color,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: foreground, fontWeight: FontWeight.w700),
      ),
    );
  }
}

// =========================================================
// REPLACEMENT BADGE
// =========================================================

class _ReplacementBadge extends StatelessWidget {
  final bool isSwap;

  const _ReplacementBadge({required this.isSwap});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isSwap ? Icons.swap_horiz : Icons.published_with_changes,
            size: 14,
            color: colorScheme.onTertiaryContainer,
          ),

          const SizedBox(width: 4),

          Text(
            isSwap ? 'Swap' : 'Replacement',
            style: TextStyle(
              color: colorScheme.onTertiaryContainer,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// =========================================================
// DETAIL ROW
// =========================================================

class _ScheduleDetail extends StatelessWidget {
  final IconData icon;
  final String text;

  const _ScheduleDetail({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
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
