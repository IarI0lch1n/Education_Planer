import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'screens/admin/admin_panel_screen.dart';
import 'screens/assignment_details_screen.dart';
import 'screens/assignment_form_screen.dart';
import 'screens/assignments_screen.dart';
import 'screens/course_details_screen.dart';
import 'screens/courses_screen.dart';
import 'screens/launch_screen.dart';
import 'screens/login_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/schedule_screen.dart';
import 'widgets/app_shell.dart';

final _scheduleNavigatorKey = GlobalKey<NavigatorState>();

final _coursesNavigatorKey = GlobalKey<NavigatorState>();

final _assignmentsNavigatorKey = GlobalKey<NavigatorState>();

final _profileNavigatorKey = GlobalKey<NavigatorState>();

late final GoRouter router;

void configureRouter({required bool loggedIn}) {
  router = GoRouter(
    initialLocation: loggedIn ? '/launch' : '/login',
    routes: [
      GoRoute(
        path: '/launch',
        builder: (context, state) {
          return const LaunchScreen();
        },
      ),

      GoRoute(
        path: '/login',
        builder: (context, state) {
          return const LoginScreen();
        },
      ),

      GoRoute(
        path: '/admin',
        builder: (context, state) {
          return const AdminPanelScreen();
        },
      ),

      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _scheduleNavigatorKey,
            routes: [
              GoRoute(
                path: '/schedule',
                builder: (context, state) {
                  return const ScheduleScreen();
                },
                routes: [
                  GoRoute(
                    path: 'course/:id',
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);

                      return CourseDetailsScreen(id: id);
                    },
                  ),
                ],
              ),
            ],
          ),

          StatefulShellBranch(
            navigatorKey: _coursesNavigatorKey,
            routes: [
              GoRoute(
                path: '/courses',
                builder: (context, state) {
                  return const CoursesScreen();
                },
                routes: [
                  GoRoute(
                    path: ':id',
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);

                      return CourseDetailsScreen(id: id);
                    },
                  ),
                ],
              ),
            ],
          ),

          StatefulShellBranch(
            navigatorKey: _assignmentsNavigatorKey,
            routes: [
              GoRoute(
                path: '/assignments',
                builder: (context, state) {
                  return const AssignmentsScreen();
                },
                routes: [
                  GoRoute(
                    path: 'new',
                    builder: (context, state) {
                      return const AssignmentFormScreen();
                    },
                  ),

                  GoRoute(
                    path: ':id',
                    builder: (context, state) {
                      final id = int.parse(state.pathParameters['id']!);

                      return AssignmentDetailsScreen(id: id);
                    },
                  ),
                ],
              ),
            ],
          ),

          StatefulShellBranch(
            navigatorKey: _profileNavigatorKey,
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) {
                  return const ProfileScreen();
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
