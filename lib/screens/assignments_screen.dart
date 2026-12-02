import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/assignment_model.dart';
import '../models/course_model.dart';
import '../models/user_model.dart';
import '../widgets/assignment_card.dart';
import '../widgets/error_view.dart';

class AssignmentsScreen extends StatelessWidget {
  const AssignmentsScreen({super.key});

  Future<void> _completeAssignment(
    BuildContext context,
    int id,
    String title,
  ) async {
    final error = await context.read<AssignmentModel>().complete(id);

    if (!context.mounted) {
      return;
    }

    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));

      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('"$title" marked as completed.')));
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>().user;

    final assignmentModel = context.watch<AssignmentModel>();

    final courseModel = context.watch<CourseModel>();

    final isStudent = user?.isStudent == true;

    final isTeacher = user?.isTeacher == true;

    return Scaffold(
      appBar: AppBar(title: const Text('Assignments')),
      floatingActionButton: isTeacher
          ? FloatingActionButton.extended(
              onPressed: () {
                context.push('/assignments/new');
              },
              icon: const Icon(Icons.add),
              label: const Text('New task'),
            )
          : null,
      body: _buildBody(
        context,
        assignmentModel,
        courseModel,
        isStudent,
        isTeacher,
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AssignmentModel assignmentModel,
    CourseModel courseModel,
    bool isStudent,
    bool isTeacher,
  ) {
    if (assignmentModel.isLoading || courseModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (assignmentModel.error != null) {
      return ErrorView(
        message: assignmentModel.error!,
        onRetry: () {
          context.read<AssignmentModel>().load();
        },
      );
    }

    if (courseModel.error != null) {
      return ErrorView(
        message: courseModel.error!,
        onRetry: () {
          context.read<CourseModel>().load();
        },
      );
    }

    final theme = Theme.of(context);

    final colorScheme = theme.colorScheme;

    String subtitle;

    if (isStudent) {
      subtitle =
          '${assignmentModel.remainingCount} remaining · '
          '${assignmentModel.completedCount} completed';
    } else if (isTeacher) {
      subtitle =
          '${assignmentModel.count} assignments · '
          '${assignmentModel.completedRecipientCount}'
          '/'
          '${assignmentModel.assignedRecipientCount} student completions';
    } else {
      subtitle = '${assignmentModel.count} assignments';
    }

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([
          context.read<AssignmentModel>().load(),
          context.read<CourseModel>().load(),
        ]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            isTeacher ? 'Teaching assignments' : 'My assignments',
            style: theme.textTheme.headlineSmall,
          ),

          const SizedBox(height: 4),

          Text(
            subtitle,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),

          const SizedBox(height: 20),

          TextField(
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'Search assignments',
              prefixIcon: Icon(Icons.search),
            ),
            onSubmitted: (value) {
              context.read<AssignmentModel>().load(search: value);
            },
          ),

          if (isStudent) ...[
            const SizedBox(height: 20),

            Text('Status', style: theme.textTheme.titleSmall),

            const SizedBox(height: 8),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: assignmentModel.search.isEmpty,
                    onSelected: (_) {
                      context.read<AssignmentModel>().load(search: '');
                    },
                  ),

                  const SizedBox(width: 8),

                  FilterChip(
                    label: const Text('Pending'),
                    selected: assignmentModel.search == 'New',
                    onSelected: (_) {
                      context.read<AssignmentModel>().load(search: 'New');
                    },
                  ),

                  const SizedBox(width: 8),

                  FilterChip(
                    label: const Text('Completed'),
                    selected: assignmentModel.search == 'Completed',
                    onSelected: (_) {
                      context.read<AssignmentModel>().load(search: 'Completed');
                    },
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),

          if (assignmentModel.assignments.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(
                  isTeacher
                      ? 'No teaching assignments yet.'
                      : 'No assignments found.',
                ),
              ),
            ),

          ...assignmentModel.assignments.map((assignment) {
            final course = courseModel.byId(assignment.courseId);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AssignmentCard(
                assignment: assignment,
                courseName: course?.name ?? 'Unknown course',
                isCompleting: assignmentModel.isCompleting(assignment.id),
                onComplete: isStudent
                    ? () {
                        _completeAssignment(
                          context,
                          assignment.id,
                          assignment.title,
                        );
                      }
                    : null,
                onTap: isTeacher
                    ? () {
                        context.push('/assignments/${assignment.id}');
                      }
                    : null,
              ),
            );
          }),

          if (assignmentModel.isLoadingMore)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (assignmentModel.hasMore)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                onPressed: () {
                  context.read<AssignmentModel>().loadMore();
                },
                icon: const Icon(Icons.expand_more),
                label: const Text('Load more'),
              ),
            ),

          const SizedBox(height: 90),
        ],
      ),
    );
  }
}
