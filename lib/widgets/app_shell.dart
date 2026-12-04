import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/assignment_model.dart';
import '../models/course_model.dart';
import '../models/schedule_model.dart';
import '../models/user_model.dart';
import 'theme_settings_button.dart';

class AppShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const AppShell({
    super.key,
    required this.navigationShell,
  });

  void _refreshSection(
    BuildContext context,
    int index,
  ) {
    switch (index) {
      case 0:
        context
            .read<ScheduleModel>()
            .loadCurrent();
        break;

      case 1:
        context
            .read<CourseModel>()
            .load();
        break;

      case 2:
        context
            .read<AssignmentModel>()
            .load();
        break;

      case 3:
        context
            .read<UserModel>()
            .load();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: navigationShell,
          ),

          Positioned(
            top:
                MediaQuery.paddingOf(context)
                        .top +
                    4,
            right: 6,
            child:
                const ThemeSettingsButton(
              onAppBar: true,
            ),
          ),
        ],
      ),

      bottomNavigationBar:
          NavigationBar(
        selectedIndex:
            navigationShell.currentIndex,

        onDestinationSelected:
            (index) {
          navigationShell.goBranch(
            index,
            initialLocation:
                index ==
                    navigationShell
                        .currentIndex,
          );

          _refreshSection(
            context,
            index,
          );
        },

        destinations: [
          const NavigationDestination(
            icon: Icon(
              Icons
                  .calendar_month_outlined,
            ),
            selectedIcon: Icon(
              Icons.calendar_month,
            ),
            label: 'Schedule',
          ),

          const NavigationDestination(
            icon: Icon(
              Icons.menu_book_outlined,
            ),
            selectedIcon: Icon(
              Icons.menu_book,
            ),
            label: 'Courses',
          ),

          NavigationDestination(
            icon:
                Consumer<
                    AssignmentModel>(
              builder:
                  (
                    context,
                    model,
                    child,
                  ) {
                return Badge(
                  isLabelVisible:
                      model
                              .remainingCount >
                          0,
                  label: Text(
                    '${model.remainingCount}',
                  ),
                  child: child,
                );
              },
              child: const Icon(
                Icons
                    .assignment_outlined,
              ),
            ),

            selectedIcon:
                Consumer<
                    AssignmentModel>(
              builder:
                  (
                    context,
                    model,
                    child,
                  ) {
                return Badge(
                  isLabelVisible:
                      model
                              .remainingCount >
                          0,
                  label: Text(
                    '${model.remainingCount}',
                  ),
                  child: child,
                );
              },
              child: const Icon(
                Icons.assignment,
              ),
            ),

            label: 'Assignments',
          ),

          const NavigationDestination(
            icon: Icon(
              Icons.person_outline,
            ),
            selectedIcon: Icon(
              Icons.person,
            ),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}