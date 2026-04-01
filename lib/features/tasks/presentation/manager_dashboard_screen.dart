import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../services/auth_service.dart';
import '../../../services/firestore_service.dart';
import '../domain/task_model.dart';
import '../../../features/auth/domain/user_model.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/providers/theme_provider.dart';

class ManagerDashboardScreen extends StatefulWidget {
  const ManagerDashboardScreen({super.key});

  @override
  State<ManagerDashboardScreen> createState() => _ManagerDashboardScreenState();
}

class _ManagerDashboardScreenState extends State<ManagerDashboardScreen> {
  int _selectedNavIndex = 0;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWideScreen = screenWidth > 900;

    return Scaffold(
      body: Row(
        children: [
          if (isWideScreen) _buildSideNav(),
          Expanded(
            child: Column(
              children: [
                _buildTopBar(),
                Expanded(
                  child: _buildContent(),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: isWideScreen ? null : _buildBottomNav(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/create-task'),
        icon: const Icon(Icons.add),
        label: const Text('New Task'),
      ),
    );
  }

  Widget _buildSideNav() {
    return Container(
      width: 250,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(
          right: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 24),
          _buildNavHeader(),
          const SizedBox(height: 32),
          _buildNavItem(
              0, Icons.dashboard_outlined, Icons.dashboard, 'Dashboard'),
          _buildNavItem(1, Icons.task_outlined, Icons.task, 'Tasks'),
          _buildNavItem(2, Icons.people_outline, Icons.people, 'Workers'),
          _buildNavItem(
              3, Icons.bar_chart_outlined, Icons.bar_chart, 'Reports'),
          const Spacer(),
          _buildNavItem(4, Icons.notifications_outlined, Icons.notifications,
              'Notifications'),
          const Divider(),
          _buildLogoutButton(),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildNavHeader() {
    final user = context.watch<AuthService>().currentUserModel;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.work_outline,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Worker Mgmt',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  user?.name ?? 'Manager',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(
      int index, IconData icon, IconData selectedIcon, String label) {
    final isSelected = _selectedNavIndex == index;
    return ListTile(
      leading: Icon(
        isSelected ? selectedIcon : icon,
        color: isSelected ? AppTheme.primaryColor : Colors.grey.shade600,
      ),
      title: Text(
        label,
        style: TextStyle(
          color: isSelected ? AppTheme.primaryColor : Colors.grey.shade700,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      selected: isSelected,
      selectedTileColor: AppTheme.primaryColor.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onTap: () {
        if (index == 4) {
          context.push('/notifications');
        } else {
          setState(() => _selectedNavIndex = index);
        }
      },
    );
  }

  Widget _buildLogoutButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ListTile(
        leading: const Icon(Icons.logout, color: Colors.red),
        title: const Text('Logout', style: TextStyle(color: Colors.red)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        onTap: _handleLogout,
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        children: [
          Text(
            _getPageTitle(),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.push('/notifications'),
          ),
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, _) {
              return IconButton(
                icon: Icon(
                  themeProvider.themeMode == ThemeMode.dark
                      ? Icons.light_mode
                      : Icons.dark_mode,
                ),
                onPressed: () => themeProvider.toggleTheme(),
                tooltip: themeProvider.themeMode == ThemeMode.dark
                    ? 'Switch to Light Mode'
                    : 'Switch to Dark Mode',
              );
            },
          ),
          const SizedBox(width: 8),
          _buildUserMenu(),
        ],
      ),
    );
  }

  String _getPageTitle() {
    switch (_selectedNavIndex) {
      case 0:
        return 'Dashboard';
      case 1:
        return 'Task Management';
      case 2:
        return 'Workers';
      case 3:
        return 'Reports';
      default:
        return 'Dashboard';
    }
  }

  Widget _buildUserMenu() {
    final user = context.watch<AuthService>().currentUserModel;
    return PopupMenuButton<String>(
      offset: const Offset(0, 40),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
            child: Text(
              user?.name.isNotEmpty == true ? user!.name[0].toUpperCase() : 'M',
              style: const TextStyle(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(user?.name ?? 'Manager'),
          const Icon(Icons.arrow_drop_down),
        ],
      ),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'theme',
          child: Consumer<ThemeProvider>(
            builder: (context, themeProvider, _) {
              return Row(
                children: [
                  Icon(
                    themeProvider.themeMode == ThemeMode.dark
                        ? Icons.light_mode
                        : Icons.dark_mode,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    themeProvider.themeMode == ThemeMode.dark
                        ? 'Light Mode'
                        : 'Dark Mode',
                  ),
                ],
              );
            },
          ),
        ),
        const PopupMenuItem(value: 'profile', child: Text('Profile')),
        const PopupMenuItem(
          value: 'logout',
          child: Text('Logout', style: TextStyle(color: Colors.red)),
        ),
      ],
      onSelected: (value) {
        if (value == 'logout') _handleLogout();
        if (value == 'theme') {
          context.read<ThemeProvider>().toggleTheme();
        }
      },
    );
  }

  Widget _buildBottomNav() {
    return NavigationBar(
      selectedIndex: _selectedNavIndex,
      onDestinationSelected: (index) =>
          setState(() => _selectedNavIndex = index),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard),
          label: 'Dashboard',
        ),
        NavigationDestination(
          icon: Icon(Icons.task_outlined),
          selectedIcon: Icon(Icons.task),
          label: 'Tasks',
        ),
        NavigationDestination(
          icon: Icon(Icons.people_outline),
          selectedIcon: Icon(Icons.people),
          label: 'Workers',
        ),
        NavigationDestination(
          icon: Icon(Icons.bar_chart_outlined),
          selectedIcon: Icon(Icons.bar_chart),
          label: 'Reports',
        ),
      ],
    );
  }

  Widget _buildContent() {
    switch (_selectedNavIndex) {
      case 0:
        return _buildDashboardView();
      case 1:
        return _buildTasksView();
      case 2:
        return _buildWorkersView();
      case 3:
        return _buildReportsView();
      default:
        return _buildDashboardView();
    }
  }

  Widget _buildDashboardView() {
    final authService = context.watch<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final currentUser = authService.currentUserModel;
    final managerId = currentUser?.uid;
    final adminId = currentUser?.adminId;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FutureBuilder<Map<String, dynamic>>(
            future: firestoreService.getTeamStats(adminId: adminId),
            builder: (context, snapshot) {
              final stats = snapshot.data ?? {};
              return _buildStatsGrid(stats);
            },
          ),
          const SizedBox(height: 32),
          const Text(
            'Recent Tasks',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          StreamBuilder<List<TaskModel>>(
            stream: firestoreService.tasksStream(adminId: adminId),
            builder: (context, snapshot) {
              final tasks = snapshot.data ?? [];
              final recentTasks = tasks.take(5).toList();

              if (recentTasks.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: Text('No tasks yet')),
                  ),
                );
              }

              return _buildTasksTable(recentTasks);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(Map<String, dynamic> stats) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width > 800 ? 4 : 2;
        final aspectRatio = width > 600 ? 1.8 : 2.0;

        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: aspectRatio,
          children: [
            _buildStatCard(
              'Total Tasks',
              '${stats['totalTasks'] ?? 0}',
              Icons.task_alt,
              AppTheme.primaryColor,
            ),
            _buildStatCard(
              'In Progress',
              '${stats['inProgress'] ?? 0}',
              Icons.pending_actions,
              AppTheme.warningColor,
            ),
            _buildStatCard(
              'Completed',
              '${stats['completed'] ?? 0}',
              Icons.check_circle_outline,
              AppTheme.successColor,
            ),
            _buildStatCard(
              'Overdue',
              '${stats['overdue'] ?? 0}',
              Icons.warning_amber,
              AppTheme.errorColor,
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 11,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTasksView() {
    final authService = context.watch<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final currentUser = authService.currentUserModel;
    final managerId = currentUser?.uid;
    final adminId = currentUser?.adminId;

    return StreamBuilder<List<TaskModel>>(
      stream: firestoreService.tasksStream(adminId: adminId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Loading tasks...');
        }

        final tasks = snapshot.data ?? [];

        if (tasks.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.task_alt,
            title: 'No tasks yet',
            subtitle: 'Create your first task to get started',
            action: ElevatedButton.icon(
              onPressed: () => context.push('/create-task'),
              icon: const Icon(Icons.add),
              label: const Text('Create Task'),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.all(24),
          child: _buildTasksTable(tasks),
        );
      },
    );
  }

  Widget _buildTasksTable(List<TaskModel> tasks) {
    return Card(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Title')),
            DataColumn(label: Text('Assigned To')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Priority')),
            DataColumn(label: Text('Deadline')),
            DataColumn(label: Text('Actions')),
          ],
          rows: tasks.map((task) {
            return DataRow(
              cells: [
                DataCell(
                  Text(
                    task.title,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  onTap: () => context.push('/task/${task.id}'),
                ),
                DataCell(Text(task.workerName)),
                DataCell(StatusChip(status: task.status)),
                DataCell(PriorityChip(priority: task.priority)),
                DataCell(
                  task.deadline != null
                      ? Text(
                          DateHelpers.formatDate(task.deadline!),
                          style: TextStyle(
                            color: task.isOverdue ? AppTheme.errorColor : null,
                          ),
                        )
                      : const Text('-'),
                ),
                DataCell(Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.visibility_outlined),
                      onPressed: () => context.push('/task/${task.id}'),
                      tooltip: 'View',
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => context.push('/edit-task/${task.id}'),
                      tooltip: 'Edit',
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                      onPressed: () => _deleteTask(task),
                      tooltip: 'Delete',
                    ),
                  ],
                )),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildWorkersView() {
    final authService = context.watch<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final currentUser = authService.currentUserModel;
    final managerId = currentUser?.uid;
    final adminId = currentUser?.adminId;

    return StreamBuilder<List<UserModel>>(
      stream: firestoreService.workersStream(
          managerId: managerId, adminId: adminId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Loading workers...');
        }

        final workers = snapshot.data ?? [];

        if (workers.isEmpty) {
          return const EmptyStateWidget(
            icon: Icons.people,
            title: 'No workers yet',
            subtitle: 'Workers assigned to you will appear here',
          );
        }

        return Padding(
          padding: const EdgeInsets.all(24),
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 350,
              childAspectRatio: 1.2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: workers.length,
            itemBuilder: (context, index) {
              return _buildWorkerCard(workers[index]);
            },
          ),
        );
      },
    );
  }

  Widget _buildWorkerCard(UserModel worker) {
    final firestoreService = context.read<FirestoreService>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                  child: Text(
                    worker.name.isNotEmpty ? worker.name[0].toUpperCase() : 'W',
                    style: const TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        worker.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        worker.phone ?? worker.email ?? '',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: worker.isActive
                        ? AppTheme.successColor.withValues(alpha: 0.2)
                        : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    worker.isActive ? 'Active' : 'Inactive',
                    style: TextStyle(
                      color:
                          worker.isActive ? AppTheme.successColor : Colors.grey,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            FutureBuilder<Map<String, dynamic>>(
              future: firestoreService.getWorkerPerformance(worker.uid),
              builder: (context, snapshot) {
                final stats = snapshot.data ?? {};
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildWorkerStat('Tasks', '${stats['totalTasks'] ?? 0}'),
                    _buildWorkerStat('Done', '${stats['completed'] ?? 0}'),
                    _buildWorkerStat(
                        'Rate', '${stats['completionRate'] ?? 0}%'),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkerStat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildReportsView() {
    return Center(
      child: ElevatedButton.icon(
        onPressed: () => context.push('/reports'),
        icon: const Icon(Icons.bar_chart),
        label: const Text('View Full Reports'),
      ),
    );
  }

  Future<void> _deleteTask(TaskModel task) async {
    final confirmed = await UiHelpers.showConfirmDialog(
      context,
      title: 'Delete Task',
      message: 'Are you sure you want to delete "${task.title}"?',
      confirmText: 'Delete',
      confirmColor: Colors.red,
    );

    if (confirmed == true && mounted) {
      try {
        await context.read<FirestoreService>().deleteTask(task.id);
        if (mounted) {
          UiHelpers.showSnackBar(context, 'Task deleted successfully');
        }
      } catch (e) {
        if (mounted) {
          UiHelpers.showSnackBar(context, 'Failed to delete task',
              isError: true);
        }
      }
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await UiHelpers.showConfirmDialog(
      context,
      title: 'Logout',
      message: 'Are you sure you want to logout?',
      confirmText: 'Logout',
      confirmColor: Colors.red,
    );

    if (confirmed == true && mounted) {
      await context.read<AuthService>().signOut();
      if (mounted) {
        UiHelpers.showSnackBar(context, 'Logged out successfully');
        context.go('/login');
      }
    }
  }
}
