import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/auth_service.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/phone_login_screen.dart';
import '../features/auth/presentation/import_users_screen.dart';
import '../features/tasks/presentation/worker_dashboard_screen.dart';
import '../features/tasks/presentation/manager_dashboard_screen.dart';
import '../features/tasks/presentation/admin_dashboard_screen.dart';
import '../features/tasks/presentation/task_detail_screen.dart';
import '../features/tasks/presentation/create_task_screen.dart';
import '../features/workers/presentation/workers_list_screen.dart';
import '../features/workers/presentation/user_management_screen.dart';
import '../features/reports/presentation/reports_dashboard_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/chat/presentation/conversations_screen.dart';
import '../features/chat/presentation/chat_screen.dart';
import '../features/subscription/presentation/subscription_screen.dart';
import '../features/defects/presentation/report_defect_screen.dart';
import '../features/defects/presentation/admin_defects_screen.dart';
import '../features/defects/presentation/defect_detail_screen.dart';
import '../features/defects/presentation/worker_defects_screen.dart';
import '../features/settings/presentation/telegram_settings_screen.dart';
import '../features/settings/presentation/language_settings_screen.dart';
import '../core/widgets/splash_screen.dart';

class AppRouter {
  static GoRouter router(AuthService authService) {
    return GoRouter(
      refreshListenable: authService,
      initialLocation: '/',
      redirect: (context, state) {
        final isLoggedIn = authService.isLoggedIn;
        final isLoading = authService.isLoading;
        final currentUser = authService.currentUserModel;
        final currentPath = state.matchedLocation;

        final isAuthRoute =
            currentPath == '/login' || currentPath == '/phone-login';

        final isSplashRoute = currentPath == '/';

        debugPrint(
            'Router: path=$currentPath, isLoggedIn=$isLoggedIn, isLoading=$isLoading');

        // Still loading - stay where we are (don't redirect)
        if (isLoading) {
          debugPrint('Router: isLoading, returning null');
          return null;
        }

        // Not logged in - go to login (unless already on auth route)
        if (!isLoggedIn) {
          final result = isAuthRoute ? null : '/login';
          debugPrint('Router: !isLoggedIn, returning $result');
          return result;
        }

        // Logged in - redirect away from auth routes and splash
        if (isLoggedIn && (isAuthRoute || isSplashRoute)) {
          if (currentUser != null) {
            switch (currentUser.role) {
              case 'worker':
                return '/worker-dashboard';
              case 'manager':
                return '/manager-dashboard';
              case 'admin':
                return '/admin-dashboard';
            }
          }
          return '/worker-dashboard';
        }

        return null;
      },
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/phone-login',
          builder: (context, state) => const PhoneLoginScreen(),
        ),
        GoRoute(
          path: '/worker-dashboard',
          builder: (context, state) => const WorkerDashboardScreen(),
        ),
        GoRoute(
          path: '/manager-dashboard',
          builder: (context, state) => const ManagerDashboardScreen(),
        ),
        GoRoute(
          path: '/admin-dashboard',
          builder: (context, state) => const AdminDashboardScreen(),
        ),
        GoRoute(
          path: '/task/:taskId',
          builder: (context, state) {
            final taskId = state.pathParameters['taskId']!;
            return TaskDetailScreen(taskId: taskId);
          },
        ),
        GoRoute(
          path: '/create-task',
          builder: (context, state) {
            final defectId = state.uri.queryParameters['defectId'];
            return CreateTaskScreen(preSelectedDefectId: defectId);
          },
        ),
        GoRoute(
          path: '/edit-task/:taskId',
          builder: (context, state) {
            final taskId = state.pathParameters['taskId']!;
            final defectId = state.uri.queryParameters['defectId'];
            return CreateTaskScreen(
                taskId: taskId, preSelectedDefectId: defectId);
          },
        ),
        GoRoute(
          path: '/workers',
          builder: (context, state) => const WorkersListScreen(),
        ),
        GoRoute(
          path: '/user-management',
          builder: (context, state) => const UserManagementScreen(),
        ),
        GoRoute(
          path: '/reports',
          builder: (context, state) => const ReportsDashboardScreen(),
        ),
        GoRoute(
          path: '/notifications',
          builder: (context, state) => const NotificationsScreen(),
        ),
        GoRoute(
          path: '/messages',
          builder: (context, state) => const ConversationsScreen(),
        ),
        GoRoute(
          path: '/chat/:conversationId',
          builder: (context, state) {
            final conversationId = state.pathParameters['conversationId']!;
            return ChatScreen(conversationId: conversationId);
          },
        ),
        GoRoute(
          path: '/subscription',
          builder: (context, state) => const SubscriptionScreen(),
        ),
        GoRoute(
          path: '/report-defect',
          builder: (context, state) => const ReportDefectScreen(),
        ),
        GoRoute(
          path: '/defects',
          builder: (context, state) => const AdminDefectsScreen(),
        ),
        GoRoute(
          path: '/defect/:defectId',
          builder: (context, state) {
            final defectId = state.pathParameters['defectId']!;
            return DefectDetailScreen(defectId: defectId);
          },
        ),
        GoRoute(
          path: '/my-defects',
          builder: (context, state) => const WorkerDefectsScreen(),
        ),
        GoRoute(
          path: '/import-users',
          builder: (context, state) => const ImportUsersScreen(),
        ),
        GoRoute(
          path: '/language-settings',
          builder: (context, state) => const LanguageSettingsScreen(),
        ),
        GoRoute(
          path: '/telegram-settings',
          builder: (context, state) => const TelegramSettingsScreen(),
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: Text('Page not found: ${state.matchedLocation}'),
        ),
      ),
    );
  }
}
