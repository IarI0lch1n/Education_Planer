import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'data/api_config.dart';
import 'data/auth_api.dart';
import 'data/http_admin_repository.dart';
import 'data/http_assignment_repository.dart';
import 'data/http_course_repository.dart';
import 'data/http_group_repository.dart';
import 'data/http_schedule_repository.dart';
import 'data/http_student_repository.dart';
import 'data/http_teacher_repository.dart';
import 'data/http_user_repository.dart';
import 'data/token_store.dart';

import 'models/admin_model.dart';
import 'models/assignment_model.dart';
import 'models/course_model.dart';
import 'models/group_model.dart';
import 'models/schedule_model.dart';
import 'models/student_model.dart';
import 'models/teacher_model.dart';
import 'models/theme_model.dart';
import 'models/user_model.dart';

import 'router.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final tokens = TokenStore();

  final themeModel = ThemeModel();

  await themeModel.load();

  final loggedIn = await tokens.read() != null;

  configureRouter(loggedIn: loggedIn);

  void onUnauthorized() {
    router.go('/login');
  }

  final authApi = AuthApi(apiBaseUrl, tokens);

  final userRepository = HttpUserRepository(
    apiBaseUrl,
    tokens,
    onUnauthorized: onUnauthorized,
  );

  final courseRepository = HttpCourseRepository(
    apiBaseUrl,
    tokens,
    onUnauthorized: onUnauthorized,
  );

  final assignmentRepository = HttpAssignmentRepository(
    apiBaseUrl,
    tokens,
    onUnauthorized: onUnauthorized,
  );

  final scheduleRepository = HttpScheduleRepository(
    apiBaseUrl,
    tokens,
    onUnauthorized: onUnauthorized,
  );

  final studentRepository = HttpStudentRepository(
    apiBaseUrl,
    tokens,
    onUnauthorized: onUnauthorized,
  );

  final teacherRepository = HttpTeacherRepository(
    apiBaseUrl,
    tokens,
    onUnauthorized: onUnauthorized,
  );

  final groupRepository = HttpGroupRepository(
    apiBaseUrl,
    tokens,
    onUnauthorized: onUnauthorized,
  );

  final adminRepository = HttpAdminRepository(
    apiBaseUrl,
    tokens,
    onUnauthorized: onUnauthorized,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeModel),

        Provider<AuthApi>.value(value: authApi),

        ChangeNotifierProvider(
          create: (_) {
            final model = UserModel(userRepository);

            if (loggedIn) {
              model.load();
            }

            return model;
          },
        ),

        ChangeNotifierProvider(
          create: (_) {
            final model = ScheduleModel(scheduleRepository);

            if (loggedIn) {
              model.loadCurrent();
            }

            return model;
          },
        ),

        ChangeNotifierProvider(
          create: (_) {
            final model = CourseModel(courseRepository);

            if (loggedIn) {
              model.load();
            }

            return model;
          },
        ),

        ChangeNotifierProvider(
          create: (_) {
            final model = AssignmentModel(assignmentRepository);

            if (loggedIn) {
              model.load();
            }

            return model;
          },
        ),

        ChangeNotifierProvider(create: (_) => StudentModel(studentRepository)),

        ChangeNotifierProvider(create: (_) => TeacherModel(teacherRepository)),

        ChangeNotifierProvider(create: (_) => GroupModel(groupRepository)),

        ChangeNotifierProvider(create: (_) => AdminModel(adminRepository)),
      ],
      child: const EduPlanApp(),
    ),
  );
}

class EduPlanApp extends StatelessWidget {
  const EduPlanApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeModel>();

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'EduPlan',

      theme: AppTheme.light,

      darkTheme: AppTheme.dark,

      themeMode: theme.themeMode,

      routerConfig: router,
    );
  }
}
