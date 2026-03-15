import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../services/auth_service.dart';
import '../../../services/firestore_service.dart';
import '../../../features/auth/domain/user_model.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/theme/app_theme.dart';

class WorkersListScreen extends StatelessWidget {
  const WorkersListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final currentUser = authService.currentUserModel;
    final managerId = currentUser?.isManager == true ? currentUser?.uid : null;
    final adminId = currentUser?.isAdmin == true ? currentUser?.uid : currentUser?.adminId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workers'),
      ),
      body: StreamBuilder<List<UserModel>>(
        stream: firestoreService.workersStream(managerId: managerId, adminId: adminId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading workers...');
          }

          final workers = snapshot.data ?? [];

          if (workers.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.people,
              title: 'No workers',
              subtitle: 'Workers will appear here once assigned to you',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: workers.length,
            itemBuilder: (context, index) {
              return _buildWorkerTile(context, workers[index], firestoreService);
            },
          );
        },
      ),
    );
  }

  Widget _buildWorkerTile(
    BuildContext context,
    UserModel worker,
    FirestoreService firestoreService,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          radius: 28,
          backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
          child: Text(
            worker.name.isNotEmpty ? worker.name[0].toUpperCase() : 'W',
            style: const TextStyle(
              color: AppTheme.primaryColor,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
        ),
        title: Text(
          worker.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              worker.phone ?? worker.email ?? '',
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
            const SizedBox(height: 8),
            FutureBuilder<Map<String, dynamic>>(
              future: firestoreService.getWorkerPerformance(worker.uid),
              builder: (context, snapshot) {
                final stats = snapshot.data ?? {};
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _buildStatBadge(
                      'Tasks: ${stats['totalTasks'] ?? 0}',
                      AppTheme.primaryColor,
                    ),
                    _buildStatBadge(
                      'Done: ${stats['completed'] ?? 0}',
                      AppTheme.successColor,
                    ),
                    _buildStatBadge(
                      '${stats['completionRate'] ?? 0}%',
                      AppTheme.warningColor,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: worker.isActive
                ? AppTheme.successColor.withValues(alpha: 0.2)
                : Colors.grey.shade200,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            worker.isActive ? 'Active' : 'Inactive',
            style: TextStyle(
              color: worker.isActive ? AppTheme.successColor : Colors.grey,
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ),
        onTap: () {
          context.push('/create-task');
        },
      ),
    );
  }

  Widget _buildStatBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
