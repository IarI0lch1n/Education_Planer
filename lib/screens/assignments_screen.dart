import 'package:flutter/material.dart';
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
    final userModel = context.watch<UserModel>();

    final assignmentModel = context.watch<AssignmentModel>();

    final courseModel = context.watch<CourseModel>();

    final user = userModel.user;

    if (userModel.isLoading && user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Assignments')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Assignments')),
      body: _buildBody(
        context,
        assignmentModel,
        courseModel,
        user?.isStudent == true,
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AssignmentModel assignmentModel,
    CourseModel courseModel,
    bool isStudent,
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
            isStudent ? 'My assignments' : 'Assignments',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            isStudent
                ? '${assignmentModel.remainingCount} remaining · '
                      '${assignmentModel.completedCount} completed'
                : '${assignmentModel.count} assignments',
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

          const SizedBox(height: 24),

          if (assignmentModel.assignments.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: Text('No assignments found.')),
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

          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
