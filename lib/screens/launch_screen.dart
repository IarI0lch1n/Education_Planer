import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/user_model.dart';
import '../widgets/error_view.dart';

class LaunchScreen extends StatelessWidget {
  const LaunchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final model = context.watch<UserModel>();

    final user = model.user;

    if (user != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) {
          return;
        }

        context.go(user.isAdmin ? '/admin' : '/schedule');
      });

      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (model.error != null && !model.isLoading) {
      return Scaffold(
        body: ErrorView(
          message: model.error!,
          onRetry: () {
            context.read<UserModel>().load();
          },
        ),
      );
    }

    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
