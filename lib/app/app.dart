import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'routes.dart';
import '../core/theme/app_theme.dart';
import '../services/auth_service.dart';

class WorkerManagementApp extends StatelessWidget {
  const WorkerManagementApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, _) {
        return MaterialApp.router(
          title: 'Worker Management',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.system,
          routerConfig: AppRouter.router(authService),
        );
      },
    );
  }
}
