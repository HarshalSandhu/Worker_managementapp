import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../services/auth_service.dart';
import '../../../services/firestore_service.dart';
import '../domain/task_model.dart';
import '../../../features/auth/domain/user_model.dart';
import '../../../features/defects/domain/defect_model.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/providers/theme_provider.dart';
import '../../../services/chat_service.dart';
import '../../chat/domain/conversation_model.dart';

class _QuickActionItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  _QuickActionItem(this.icon, this.label, this.onTap);
}

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedNavIndex = 0;

  // Search and filter state for tasks
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _filterStatus = 'all';
  String _filterPriority = 'all';
  String? _filterWorkerId;
  String? _filterAssigner;
  String? _filterAssignerId;

  // Unread message count
  int _unreadMessageCount = 0;
  StreamSubscription<int>? _unreadCountSubscription;

  @override
  void initState() {
    super.initState();
    _initUnreadCount();
  }

  void _initUnreadCount() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final authService = context.read<AuthService>();
      final chatService = context.read<ChatService>();
      final currentUser = authService.currentUserModel;

      if (currentUser != null) {
        _unreadCountSubscription =
            chatService.getTotalUnreadCount(currentUser.uid).listen(
          (count) {
            if (mounted) {
              setState(() => _unreadMessageCount = count);
            }
          },
          onError: (e) {
            debugPrint('Error getting unread count: $e');
          },
        );
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _unreadCountSubscription?.cancel();
    super.dispose();
  }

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
      floatingActionButton: _selectedNavIndex == 1
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/create-task'),
              icon: const Icon(Icons.add),
              label: const Text('New Task'),
            )
          : _selectedNavIndex == 3
              ? FloatingActionButton.extended(
                  onPressed: () => _showCreateUserDialog(),
                  icon: const Icon(Icons.person_add),
                  label: const Text('Add User'),
                )
              : null,
    );
  }

  Widget _buildSideNav() {
    return Container(
      width: 260,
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
          _buildNavItem(1, Icons.task_outlined, Icons.task, 'All Tasks'),
          _buildNavItem(2, Icons.people_outline, Icons.people, 'Workers'),
          _buildNavItem(3, Icons.manage_accounts_outlined,
              Icons.manage_accounts, 'User Management'),
          _buildNavItem(
              4, Icons.bar_chart_outlined, Icons.bar_chart, 'Reports'),
          _buildNavItem(5, Icons.chat_outlined, Icons.chat, 'Messages'),
          const Spacer(),
          _buildSubscriptionBadge(),
          const SizedBox(height: 8),
          _buildNavItem(6, Icons.notifications_outlined, Icons.notifications,
              'Notifications'),
          _buildNavItem(7, Icons.settings_outlined, Icons.settings, 'Settings'),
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
              gradient: const LinearGradient(
                colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.admin_panel_settings,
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
                  'Admin Panel',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  user?.name ?? 'Administrator',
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: ListTile(
        leading: Icon(
          isSelected ? selectedIcon : icon,
          color: isSelected ? AppTheme.primaryColor : Colors.grey.shade600,
        ),
        title: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppTheme.primaryColor : Colors.grey.shade700,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            fontSize: 14,
          ),
        ),
        selected: isSelected,
        selectedTileColor: AppTheme.primaryColor.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        onTap: () {
          if (index == 6) {
            context.push('/notifications');
          } else if (index == 7) {
            // Settings - not implemented yet
          } else {
            setState(() => _selectedNavIndex = index);
          }
        },
      ),
    );
  }

  Widget _buildLogoutButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: ListTile(
        leading: const Icon(Icons.logout, color: Colors.red),
        title: const Text('Logout',
            style: TextStyle(color: Colors.red, fontSize: 14)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        onTap: _handleLogout,
      ),
    );
  }

  Widget _buildSubscriptionBadge() {
    final user = context.watch<AuthService>().currentUserModel;
    if (user == null) return const SizedBox.shrink();

    final planName = user.subscriptionInfo.name;
    final isExpired = user.isSubscriptionExpired;

    Color badgeColor;
    switch (user.subscriptionPlan) {
      case 'enterprise':
        badgeColor = Colors.purple;
        break;
      case 'pro':
        badgeColor = AppTheme.primaryColor;
        break;
      case 'basic':
        badgeColor = Colors.blue;
        break;
      default:
        badgeColor = Colors.grey;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: InkWell(
        onTap: () => context.push('/subscription'),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                badgeColor.withValues(alpha: 0.15),
                badgeColor.withValues(alpha: 0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: badgeColor.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              Icon(
                user.subscriptionPlan == 'enterprise'
                    ? Icons.diamond
                    : user.subscriptionPlan == 'pro'
                        ? Icons.star
                        : user.subscriptionPlan == 'basic'
                            ? Icons.star_outline
                            : Icons.card_giftcard,
                color: badgeColor,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$planName Plan',
                      style: TextStyle(
                        color: badgeColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    if (isExpired)
                      const Text(
                        'Expired - Renew now',
                        style: TextStyle(
                          color: Colors.red,
                          fontSize: 11,
                        ),
                      )
                    else
                      Text(
                        'Manage subscription',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: Colors.grey.shade500,
                size: 18,
              ),
            ],
          ),
        ),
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
        return 'Admin Dashboard';
      case 1:
        return 'All Tasks';
      case 2:
        return 'Workers';
      case 3:
        return 'User Management';
      case 4:
        return 'System Reports';
      case 5:
        return 'Messages';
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.errorColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'ADMIN',
              style: TextStyle(
                color: AppTheme.errorColor,
                fontWeight: FontWeight.bold,
                fontSize: 10,
              ),
            ),
          ),
          const SizedBox(width: 8),
          CircleAvatar(
            radius: 16,
            backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
            child: Text(
              user?.name.isNotEmpty == true ? user!.name[0].toUpperCase() : 'A',
              style: const TextStyle(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(user?.name ?? 'Admin'),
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
    final bottomNavIndices = [0, 1, 3, 5];
    final currentBottomIndex = bottomNavIndices.indexOf(_selectedNavIndex);
    final safeBottomIndex = currentBottomIndex >= 0 ? currentBottomIndex : 0;

    return NavigationBar(
      selectedIndex: safeBottomIndex,
      onDestinationSelected: (index) {
        setState(() => _selectedNavIndex = bottomNavIndices[index]);
      },
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard),
          label: 'Home',
        ),
        const NavigationDestination(
          icon: Icon(Icons.task_outlined),
          selectedIcon: Icon(Icons.task),
          label: 'Tasks',
        ),
        const NavigationDestination(
          icon: Icon(Icons.manage_accounts_outlined),
          selectedIcon: Icon(Icons.manage_accounts),
          label: 'Users',
        ),
        NavigationDestination(
          icon: Badge(
            isLabelVisible: _unreadMessageCount > 0,
            label: Text(_unreadMessageCount.toString()),
            child: const Icon(Icons.chat_outlined),
          ),
          selectedIcon: const Icon(Icons.chat),
          label: 'Messages',
        ),
      ],
    );
  }

  Widget _buildContent() {
    switch (_selectedNavIndex) {
      case 0:
        return _buildDashboardView();
      case 1:
        return _buildAllTasksView();
      case 2:
        return _buildWorkersView();
      case 3:
        return _buildUserManagementView();
      case 4:
        return _buildReportsView();
      case 5:
        return _buildMessagesView();
      default:
        return _buildDashboardView();
    }
  }

  Widget _buildDashboardView() {
    final firestoreService = context.read<FirestoreService>();
    final authService = context.read<AuthService>();
    final adminId = authService.currentUserModel?.uid;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 800;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FutureBuilder<Map<String, dynamic>>(
                future: firestoreService.getTeamStats(adminId: adminId),
                builder: (context, snapshot) {
                  final stats = snapshot.data ?? {};
                  return _buildAdminStatsGrid(stats);
                },
              ),
              const SizedBox(height: 32),
              if (isNarrow) ...[
                _buildRecentTasksCard(),
                const SizedBox(height: 24),
                _buildRecentTicketsCard(),
                const SizedBox(height: 24),
                _buildQuickActionsCard(),
              ] else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 2,
                          child: _buildRecentTasksCard(),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: _buildRecentTicketsCard(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _buildQuickActionsCard(),
                  ],
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAdminStatsGrid(Map<String, dynamic> stats) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width > 1000
            ? 5
            : width > 600
                ? 3
                : 2;
        final aspectRatio = width > 600 ? 1.4 : 1.6;

        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: aspectRatio,
          children: [
            _buildStatCard('Total Users', '${(stats['totalWorkers'] ?? 0) + 1}',
                Icons.people, Colors.indigo),
            _buildStatCard('Workers', '${stats['totalWorkers'] ?? 0}',
                Icons.engineering, AppTheme.primaryColor),
            _buildStatCard('Total Tasks', '${stats['totalTasks'] ?? 0}',
                Icons.task_alt, Colors.teal),
            _buildStatCard('Completed', '${stats['completed'] ?? 0}',
                Icons.check_circle, AppTheme.successColor),
            _buildStatCard('Overdue', '${stats['overdue'] ?? 0}', Icons.warning,
                AppTheme.errorColor),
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
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 16),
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

  Widget _buildRecentTasksCard() {
    final firestoreService = context.read<FirestoreService>();
    final authService = context.read<AuthService>();
    final adminId = authService.currentUserModel?.uid ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Tasks',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () => setState(() => _selectedNavIndex = 1),
                  child: const Text('View All',
                      style: TextStyle(color: Colors.grey)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            StreamBuilder<List<TaskModel>>(
              stream: firestoreService.allTasksStream(adminId: adminId),
              builder: (context, snapshot) {
                final allTasks = snapshot.data ?? [];
                allTasks.sort((a, b) {
                  if (a.status == 'completed' && b.status != 'completed')
                    return -1;
                  if (a.status != 'completed' && b.status == 'completed')
                    return 1;
                  return b.updatedAt.compareTo(a.updatedAt);
                });
                final tasks = allTasks.take(5).toList();

                if (tasks.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('No tasks yet'),
                    ),
                  );
                }

                return Column(
                  children:
                      tasks.map((task) => _buildTaskListItem(task)).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskListItem(TaskModel task) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.task, color: AppTheme.primaryColor, size: 20),
      ),
      title: Text(
        task.title,
        style: const TextStyle(fontWeight: FontWeight.w500),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(task.workerName ?? 'Unassigned'),
      trailing: StatusChip(status: task.status),
      onTap: () => context.push('/task/${task.id}'),
    );
  }

  Widget _buildRecentTicketsCard() {
    final firestoreService = context.read<FirestoreService>();
    final authService = context.read<AuthService>();
    final adminId = authService.currentUserModel?.uid ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Recent Tickets',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () => context.push('/defects'),
                  child: const Text('View All',
                      style: TextStyle(color: Colors.grey)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            StreamBuilder<List<DefectModel>>(
              stream: firestoreService.defectsForAdminStream(adminId),
              builder: (context, snapshot) {
                final allDefects = snapshot.data ?? [];
                final activeDefects = allDefects
                    .where((d) => d.status == 'pending')
                    .take(5)
                    .toList();

                if (activeDefects.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('No active tickets'),
                    ),
                  );
                }

                return Column(
                  children: activeDefects
                      .map((defect) => _buildDefectListItem(defect))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDefectListItem(DefectModel defect) {
    Color statusColor;
    String statusText;
    switch (defect.status) {
      case 'pending':
        statusColor = Colors.orange;
        statusText = 'Pending';
        break;
      case 'in_progress':
        statusColor = Colors.grey;
        statusText = 'In Progress';
        break;
      case 'resolved':
        statusColor = Colors.green;
        statusText = 'Resolved';
        break;
      case 'rejected':
        statusColor = Colors.red;
        statusText = 'Rejected';
        break;
      default:
        statusColor = Colors.grey;
        statusText = defect.status;
    }

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.orange.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.warning, color: Colors.orange, size: 20),
      ),
      title: Text(
        defect.description,
        style: const TextStyle(fontWeight: FontWeight.w500),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text('By: ${defect.reportedByName}'),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: statusColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          statusText,
          style: TextStyle(
            color: statusColor,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      onTap: () => context.push('/defect/${defect.id}'),
    );
  }

  Widget _buildQuickActionsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quick Actions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 400;

                if (isWide) {
                  return Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                              child: _buildQuickActionCategory(
                                  'Tasks', Icons.assignment, [
                            _QuickActionItem(Icons.add_task, 'Create Task',
                                () => context.push('/create-task')),
                            _QuickActionItem(Icons.assessment, 'View Reports',
                                () => context.push('/reports')),
                            _QuickActionItem(Icons.warning, 'View Tickets',
                                () => context.push('/defects')),
                          ])),
                          const SizedBox(width: 16),
                          Expanded(
                              child: _buildQuickActionCategory(
                                  'Users', Icons.people_outline, [
                            _QuickActionItem(Icons.person_add, 'Add User',
                                () => _showCreateUserDialog()),
                            _QuickActionItem(Icons.upload_file, 'Import Users',
                                () => context.push('/import-users')),
                            _QuickActionItem(Icons.group, 'Manage Users',
                                () => setState(() => _selectedNavIndex = 3)),
                          ])),
                        ],
                      ),
                      const SizedBox(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                              child: _buildQuickActionCategory(
                                  'Settings', Icons.settings_outlined, [
                            _QuickActionItem(Icons.language, 'Language',
                                () => context.push('/language-settings')),
                            _QuickActionItem(Icons.telegram, 'Telegram Bot',
                                () => context.push('/telegram-settings')),
                          ])),
                          const SizedBox(width: 16),
                          Expanded(
                              child: _buildQuickActionCategory(
                                  'Tools', Icons.build_outlined, [
                            _QuickActionItem(Icons.sync, 'Migrate Data',
                                _migrateExistingData),
                          ])),
                        ],
                      ),
                    ],
                  );
                } else {
                  // Mobile: single column
                  return Column(
                    children: [
                      _buildQuickActionCategory('Tasks', Icons.assignment, [
                        _QuickActionItem(Icons.add_task, 'Create Task',
                            () => context.push('/create-task')),
                        _QuickActionItem(Icons.assessment, 'View Reports',
                            () => context.push('/reports')),
                        _QuickActionItem(Icons.warning, 'View Tickets',
                            () => context.push('/defects')),
                      ]),
                      const SizedBox(height: 16),
                      _buildQuickActionCategory('Users', Icons.people_outline, [
                        _QuickActionItem(Icons.person_add, 'Add User',
                            () => _showCreateUserDialog()),
                        _QuickActionItem(Icons.upload_file, 'Import Users',
                            () => context.push('/import-users')),
                        _QuickActionItem(Icons.group, 'Manage Users',
                            () => setState(() => _selectedNavIndex = 3)),
                      ]),
                      const SizedBox(height: 16),
                      _buildQuickActionCategory(
                          'Settings', Icons.settings_outlined, [
                        _QuickActionItem(Icons.language, 'Language',
                            () => context.push('/language-settings')),
                        _QuickActionItem(Icons.telegram, 'Telegram Bot',
                            () => context.push('/telegram-settings')),
                      ]),
                      const SizedBox(height: 16),
                      _buildQuickActionCategory('Tools', Icons.build_outlined, [
                        _QuickActionItem(
                            Icons.sync, 'Migrate Data', _migrateExistingData),
                      ]),
                    ],
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionCategory(
      String title, IconData icon, List<_QuickActionItem> actions) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gradientColors = isDark
        ? [
            AppTheme.primaryColor.withValues(alpha: 0.3),
            AppTheme.primaryColor.withValues(alpha: 0.15),
          ]
        : [
            AppTheme.primaryColor.withValues(alpha: 0.08),
            AppTheme.primaryColor.withValues(alpha: 0.03),
          ];
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.3)
        : AppTheme.primaryColor.withValues(alpha: 0.15);
    final iconColor = isDark ? Colors.white : AppTheme.primaryColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: iconColor),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: iconColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: borderColor,
            ),
          ),
          child: Column(
            children: actions.asMap().entries.map((entry) {
              final index = entry.key;
              final action = entry.value;
              final itemIconColor =
                  isDark ? Colors.white : AppTheme.primaryColor;
              final itemTextColor = isDark
                  ? Colors.white
                  : AppTheme.primaryColor.withValues(alpha: 0.8);
              return Column(
                children: [
                  InkWell(
                    onTap: action.onTap,
                    borderRadius: BorderRadius.vertical(
                      top: index == 0 ? const Radius.circular(10) : Radius.zero,
                      bottom: index == actions.length - 1
                          ? const Radius.circular(10)
                          : Radius.zero,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      child: Row(
                        children: [
                          Icon(action.icon, size: 18, color: itemIconColor),
                          const SizedBox(width: 10),
                          Text(
                            action.label,
                            style: TextStyle(
                              fontSize: 13,
                              color: itemTextColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          Icon(Icons.chevron_right,
                              size: 18,
                              color: isDark ? Colors.white70 : itemIconColor),
                        ],
                      ),
                    ),
                  ),
                  if (index < actions.length - 1)
                    Divider(
                        height: 1,
                        indent: 12,
                        endIndent: 12,
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.1)
                            : AppTheme.primaryColor.withValues(alpha: 0.1)),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Future<void> _migrateExistingData() async {
    final authService = context.read<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final adminId = authService.currentUserModel?.uid;

    if (adminId == null) {
      UiHelpers.showSnackBar(context, 'Admin not found', isError: true);
      return;
    }

    final confirmed = await UiHelpers.showConfirmDialog(
      context,
      title: 'Migrate Data',
      message:
          'This will assign all existing users and tasks (without an admin) to your account. Continue?',
      confirmText: 'Migrate',
    );

    if (confirmed != true) return;

    try {
      UiHelpers.showSnackBar(context, 'Migrating data...');

      final result = await firestoreService.migrateDataToAdmin(adminId);

      if (mounted) {
        UiHelpers.showSnackBar(
          context,
          'Migration complete! ${result['usersUpdated']} users and ${result['tasksUpdated']} tasks updated.',
        );
        setState(() {}); // Refresh the view
      }
    } catch (e) {
      if (mounted) {
        UiHelpers.showSnackBar(context, 'Migration failed: $e', isError: true);
      }
    }
  }

  Widget _buildQuickAction(IconData icon, String label, VoidCallback onTap) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark
        ? Colors.white.withValues(alpha: 0.15)
        : AppTheme.primaryColor.withValues(alpha: 0.1);
    final iconColor = isDark ? Colors.white : AppTheme.primaryColor;
    final textColor = isDark ? Colors.white : null;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(label, style: TextStyle(color: textColor)),
      trailing:
          Icon(Icons.chevron_right, color: isDark ? Colors.white70 : null),
      onTap: onTap,
    );
  }

  Widget _buildAllTasksView() {
    final firestoreService = context.read<FirestoreService>();
    final authService = context.read<AuthService>();
    final adminId = authService.currentUserModel?.uid ?? '';

    debugPrint('_buildAllTasksView: adminId = $adminId');

    return StreamBuilder<List<TaskModel>>(
      stream: firestoreService.allTasksStream(adminId: adminId),
      builder: (context, snapshot) {
        debugPrint(
            '_buildAllTasksView: connectionState = ${snapshot.connectionState}');
        debugPrint('_buildAllTasksView: hasError = ${snapshot.hasError}');
        if (snapshot.hasError) {
          debugPrint('_buildAllTasksView: error = ${snapshot.error}');
          return Center(
            child: Text('Error: ${snapshot.error}',
                style: const TextStyle(color: Colors.red)),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Loading tasks...');
        }

        final allTasks = snapshot.data ?? [];
        debugPrint('_buildAllTasksView: got ${allTasks.length} tasks');

        if (allTasks.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.task_alt,
            title: 'No tasks in the system',
            action: ElevatedButton.icon(
              onPressed: () => context.push('/create-task'),
              icon: const Icon(Icons.add),
              label: const Text('Create Task'),
            ),
          );
        }

        // Apply filters
        var filteredTasks = allTasks.where((task) {
          // Search query filter
          if (_searchQuery.isNotEmpty) {
            final query = _searchQuery.toLowerCase();
            final matchesTitle = task.title.toLowerCase().contains(query);
            final matchesWorker =
                (task.workerName ?? '').toLowerCase().contains(query);
            final matchesDescription =
                task.description.toLowerCase().contains(query);
            if (!matchesTitle && !matchesWorker && !matchesDescription) {
              return false;
            }
          }

          // Status filter
          if (_filterStatus != 'all' && task.status != _filterStatus) {
            return false;
          }

          // Priority filter
          if (_filterPriority != 'all' && task.priority != _filterPriority) {
            return false;
          }

          // Worker filter
          if (_filterWorkerId != null && task.workerName != _filterWorkerId) {
            return false;
          }

          // Assigner filter
          if (_filterAssigner != null) {
            final taskAssigner = task.assignerName ?? task.adminName;
            if (taskAssigner != _filterAssigner) {
              return false;
            }
          }

          return true;
        }).toList();

        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              _buildSearchAndFilters(allTasks),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    '${filteredTasks.length} of ${allTasks.length} tasks',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (_searchQuery.isNotEmpty ||
                      _filterStatus != 'all' ||
                      _filterPriority != 'all' ||
                      _filterWorkerId != null) ...[
                    const SizedBox(width: 12),
                    TextButton.icon(
                      onPressed: _clearFilters,
                      icon: const Icon(Icons.clear_all, size: 18),
                      label: const Text('Clear filters'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.errorColor,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: filteredTasks.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off,
                              size: 64,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No tasks match your search',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _clearFilters,
                              child: const Text('Clear filters'),
                            ),
                          ],
                        ),
                      )
                    : SingleChildScrollView(
                        child: _buildTasksTable(filteredTasks),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchAndFilters(List<TaskModel> allTasks) {
    // Get unique workers from tasks for the dropdown
    final workerMap = <String, String>{};
    for (var task in allTasks) {
      if (task.workerName.isNotEmpty && task.workerName != null) {
        workerMap[task.workerName] = task.workerName!;
      }
    }

    return Card(
      color: AppTheme.primaryColor.withValues(alpha: 0.03),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: AppTheme.primaryColor.withValues(alpha: 0.15),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.filter_list, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                Text(
                  'Search & Filter Tasks',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                // Search field
                SizedBox(
                  width: 350,
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search by task name or worker...',
                            prefixIcon: Icon(Icons.search,
                                color: AppTheme.primaryColor),
                            filled: true,
                            fillColor:
                                AppTheme.primaryColor.withValues(alpha: 0.05),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                color: AppTheme.primaryColor
                                    .withValues(alpha: 0.3),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                color: AppTheme.primaryColor
                                    .withValues(alpha: 0.3),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                color: AppTheme.primaryColor,
                                width: 2,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                          onSubmitted: (value) {
                            setState(() => _searchQuery = value);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: () {
                          setState(() => _searchQuery = _searchController.text);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('Search'),
                      ),
                    ],
                  ),
                ),

                // Status filter
                SizedBox(
                  width: 160,
                  child: DropdownButtonFormField<String>(
                    value: _filterStatus,
                    decoration: InputDecoration(
                      labelText: 'Status',
                      filled: true,
                      fillColor: AppTheme.primaryColor.withValues(alpha: 0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: AppTheme.primaryColor.withValues(alpha: 0.3),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: AppTheme.primaryColor.withValues(alpha: 0.3),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: AppTheme.primaryColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    dropdownColor: Colors.white,
                    items: [
                      const DropdownMenuItem(
                          value: 'all', child: Text('All Status')),
                      DropdownMenuItem(
                          value: 'pending',
                          child: Text('Pending',
                              style: TextStyle(color: Colors.grey.shade700))),
                      DropdownMenuItem(
                          value: 'completed',
                          child: Text('Completed',
                              style: TextStyle(color: Colors.green.shade700))),
                      DropdownMenuItem(
                          value: 'checked',
                          child: Text('Checked',
                              style: TextStyle(color: AppTheme.primaryColor))),
                    ],
                    onChanged: (value) {
                      setState(() => _filterStatus = value ?? 'all');
                    },
                  ),
                ),

                // Priority filter
                SizedBox(
                  width: 160,
                  child: DropdownButtonFormField<String>(
                    value: _filterPriority,
                    decoration: InputDecoration(
                      labelText: 'Priority',
                      filled: true,
                      fillColor: AppTheme.primaryColor.withValues(alpha: 0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: AppTheme.primaryColor.withValues(alpha: 0.3),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: AppTheme.primaryColor.withValues(alpha: 0.3),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: AppTheme.primaryColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    dropdownColor: Colors.white,
                    items: [
                      const DropdownMenuItem(
                          value: 'all', child: Text('All Priority')),
                      DropdownMenuItem(
                          value: 'high',
                          child: Text('High',
                              style: TextStyle(
                                  color: Colors.red.shade700,
                                  fontWeight: FontWeight.w600))),
                      DropdownMenuItem(
                          value: 'medium',
                          child: Text('Medium',
                              style: TextStyle(
                                  color: Colors.orange.shade700,
                                  fontWeight: FontWeight.w600))),
                      DropdownMenuItem(
                          value: 'low',
                          child: Text('Low',
                              style: TextStyle(
                                  color: Colors.green.shade700,
                                  fontWeight: FontWeight.w600))),
                    ],
                    onChanged: (value) {
                      setState(() => _filterPriority = value ?? 'all');
                    },
                  ),
                ),

                // Worker filter
                SizedBox(
                  width: 200,
                  child: DropdownButtonFormField<String?>(
                    value: _filterWorkerId,
                    decoration: InputDecoration(
                      labelText: 'Assigned To',
                      filled: true,
                      fillColor: AppTheme.primaryColor.withValues(alpha: 0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: AppTheme.primaryColor.withValues(alpha: 0.3),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: AppTheme.primaryColor.withValues(alpha: 0.3),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: AppTheme.primaryColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    dropdownColor: Colors.white,
                    items: [
                      const DropdownMenuItem(
                          value: null, child: Text('All Workers')),
                      ...workerMap.entries.map((entry) {
                        return DropdownMenuItem(
                          value: entry.key,
                          child: Text(
                            entry.value,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }),
                    ],
                    onChanged: (value) {
                      setState(() => _filterWorkerId = value);
                    },
                  ),
                ),

                // Assigner filter
                SizedBox(
                  width: 200,
                  child: DropdownButtonFormField<String?>(
                    value: _filterAssigner,
                    decoration: InputDecoration(
                      labelText: 'Assigned By',
                      filled: true,
                      fillColor: AppTheme.primaryColor.withValues(alpha: 0.05),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: AppTheme.primaryColor.withValues(alpha: 0.3),
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: AppTheme.primaryColor.withValues(alpha: 0.3),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: AppTheme.primaryColor,
                          width: 2,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                    ),
                    dropdownColor: Colors.white,
                    items: [
                      const DropdownMenuItem(
                          value: null, child: Text('All Assigners')),
                      ...allTasks
                          .map((t) => t.assignerName ?? t.adminName)
                          .toSet()
                          .where((n) => n != null && n.isNotEmpty)
                          .map((name) => DropdownMenuItem(
                                value: name,
                                child: Text(name!,
                                    overflow: TextOverflow.ellipsis),
                              )),
                    ],
                    onChanged: (value) {
                      setState(() => _filterAssigner = value);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _filterStatus = 'all';
      _filterPriority = 'all';
      _filterWorkerId = null;
      _filterAssigner = null;
    });
  }

  Widget _buildTasksTable(List<TaskModel> tasks) {
    final sortedTasks = List<TaskModel>.from(tasks);
    sortedTasks.sort((a, b) {
      final priorityCompare = b.priorityValue.compareTo(a.priorityValue);
      if (priorityCompare != 0) return priorityCompare;
      return a.priorityOrder.compareTo(b.priorityOrder);
    });

    return Card(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Title')),
            DataColumn(label: Text('Assigned To')),
            DataColumn(label: Text('Assigned By')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Priority')),
            DataColumn(label: Text('Order')),
            DataColumn(label: Text('Deadline')),
            DataColumn(label: Text('Actions')),
          ],
          rows: sortedTasks.map((task) {
            final statusColor =
                TaskStatusColors.getBackgroundColor(task.status);
            final lightBgColor =
                TaskStatusColors.getLightBackgroundColor(task.status);

            return DataRow(
              color: WidgetStateProperty.resolveWith<Color?>((states) {
                return lightBgColor;
              }),
              cells: [
                DataCell(
                  SizedBox(
                    width: 200,
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 32,
                          margin: const EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(
                            color: statusColor,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            task.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              decoration: task.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: task.isCompleted
                                  ? Colors.grey.shade600
                                  : Colors.black87,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  onTap: () => context.push('/task/${task.id}'),
                ),
                DataCell(Text(task.workerName ?? 'Unknown')),
                DataCell(
                    Text(task.assignerName ?? task.adminName ?? 'Unknown')),
                DataCell(
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      task.status.replaceAll('_', ' ').toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
                DataCell(PriorityChip(priority: task.priority)),
                DataCell(
                  task.priorityOrder > 0
                      ? Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '#${task.priorityOrder}',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        )
                      : const Text('-'),
                ),
                DataCell(
                  task.deadline != null
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (task.isOverdue)
                              Padding(
                                padding: const EdgeInsets.only(right: 4),
                                child: Icon(
                                  Icons.warning_amber,
                                  size: 16,
                                  color: AppTheme.errorColor,
                                ),
                              ),
                            Text(
                              DateHelpers.formatDate(task.deadline!),
                              style: TextStyle(
                                color:
                                    task.isOverdue ? AppTheme.errorColor : null,
                                fontWeight:
                                    task.isOverdue ? FontWeight.w600 : null,
                              ),
                            ),
                          ],
                        )
                      : const Text('-'),
                ),
                DataCell(Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.visibility_outlined, size: 20),
                      onPressed: () => context.push('/task/${task.id}'),
                      tooltip: 'View',
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: () => context.push('/edit-task/${task.id}'),
                      tooltip: 'Edit',
                    ),
                    IconButton(
                      icon: Icon(Icons.delete_outline,
                          size: 20, color: Colors.red.shade400),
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
    final firestoreService = context.read<FirestoreService>();
    final authService = context.read<AuthService>();
    final adminId = authService.currentUserModel?.uid;

    return StreamBuilder<List<UserModel>>(
      stream: firestoreService.workersStream(adminId: adminId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Loading workers...');
        }

        final workers = snapshot.data ?? [];

        if (workers.isEmpty) {
          return const EmptyStateWidget(
            icon: Icons.people,
            title: 'No workers in the system',
          );
        }

        return Padding(
          padding: const EdgeInsets.all(24),
          child: _buildWorkersGrid(workers),
        );
      },
    );
  }

  Widget _buildWorkersGrid(List<UserModel> workers) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final crossAxisCount = width > 1000
            ? 3
            : width > 600
                ? 2
                : 1;

        return GridView.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: width > 600 ? 2.2 : 2.5,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
          ),
          itemCount: workers.length,
          itemBuilder: (context, index) {
            return _buildWorkerCard(workers[index]);
          },
        );
      },
    );
  }

  Widget _buildWorkerCard(UserModel worker) {
    final firestoreService = context.read<FirestoreService>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                  child: Text(
                    worker.name.isNotEmpty ? worker.name[0].toUpperCase() : 'W',
                    style: const TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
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
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                      Text(
                        worker.phone ?? worker.email ?? '',
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey.shade600),
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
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
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder<Map<String, dynamic>>(
                future: firestoreService.getWorkerPerformance(worker.uid),
                builder: (context, snapshot) {
                  final stats = snapshot.data ?? {};
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _buildWorkerStat('Tasks', '${stats['totalTasks'] ?? 0}'),
                      _buildWorkerStat('Done', '${stats['completed'] ?? 0}'),
                      _buildWorkerStat(
                          'Rate', '${stats['completionRate'] ?? 0}%'),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkerStat(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  Widget _buildUserManagementView() {
    return const UserManagementContent();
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

  Widget _buildMessagesView() {
    final chatService = context.read<ChatService>();
    final currentUser = context.watch<AuthService>().currentUserModel;

    if (currentUser == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return StreamBuilder<List<ConversationModel>>(
      stream: chatService.getConversationsStream(currentUser.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Loading conversations...');
        }

        if (snapshot.hasError) {
          debugPrint('Messages error: ${snapshot.error}');
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(
                    'Error loading messages',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${snapshot.error}',
                    style: TextStyle(color: Colors.grey.shade600),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  if (snapshot.error.toString().contains('index'))
                    const Text(
                      'A Firestore index is required. Check the console for a link to create it.',
                      style: TextStyle(color: Colors.orange),
                      textAlign: TextAlign.center,
                    ),
                ],
              ),
            ),
          );
        }

        final conversations = snapshot.data ?? [];

        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${conversations.length} Conversations',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _showNewConversationDialog(currentUser),
                    icon: const Icon(Icons.add),
                    label: const Text('New Conversation'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: conversations.isEmpty
                    ? _buildEmptyMessagesState(currentUser)
                    : _buildConversationsList(conversations, currentUser),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyMessagesState(UserModel currentUser) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chat_bubble_outline,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No conversations yet',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start a conversation with a worker',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => _showNewConversationDialog(currentUser),
            icon: const Icon(Icons.add),
            label: const Text('New Conversation'),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationsList(
      List<ConversationModel> conversations, UserModel currentUser) {
    return Card(
      child: ListView.separated(
        itemCount: conversations.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final conversation = conversations[index];
          final otherName =
              conversation.getOtherParticipantName(currentUser.uid);
          final unreadCount =
              conversation.getUnreadCountForUser(currentUser.uid);
          final hasUnread = unreadCount > 0;

          return ListTile(
            leading: CircleAvatar(
              backgroundColor: AppTheme.primaryColor,
              child: Text(
                otherName.isNotEmpty ? otherName[0].toUpperCase() : '?',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    otherName,
                    style: TextStyle(
                      fontWeight:
                          hasUnread ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
                if (hasUnread)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      unreadCount.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            subtitle: conversation.lastMessage != null
                ? Text(
                    conversation.lastMessage!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight:
                          hasUnread ? FontWeight.w500 : FontWeight.normal,
                      color: hasUnread ? Colors.black87 : Colors.grey[600],
                    ),
                  )
                : const Text(
                    'No messages yet',
                    style: TextStyle(fontStyle: FontStyle.italic),
                  ),
            trailing: conversation.lastMessageTime != null
                ? Text(
                    _formatMessageTime(conversation.lastMessageTime!),
                    style: TextStyle(
                      fontSize: 12,
                      color: hasUnread ? AppTheme.primaryColor : Colors.grey,
                    ),
                  )
                : null,
            onTap: () => context.push('/chat/${conversation.id}'),
          );
        },
      ),
    );
  }

  String _formatMessageTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inDays == 0) {
      return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return days[time.weekday - 1];
    } else {
      return '${time.day}/${time.month}/${time.year}';
    }
  }

  Future<void> _showNewConversationDialog(UserModel currentUser) async {
    final firestoreService = context.read<FirestoreService>();
    final chatService = context.read<ChatService>();
    final adminId = currentUser.uid;

    List<UserModel> workers = [];

    try {
      workers =
          await firestoreService.getUsers(role: 'worker', adminId: adminId);
    } catch (e) {
      if (mounted) {
        UiHelpers.showSnackBar(context, 'Failed to load workers: $e',
            isError: true);
      }
      return;
    }

    if (workers.isEmpty) {
      if (mounted) {
        UiHelpers.showSnackBar(context, 'No workers found');
      }
      return;
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Start Conversation'),
        content: SizedBox(
          width: 400,
          height: 400,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: workers.length,
            itemBuilder: (context, index) {
              final worker = workers[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                  child: Text(
                    worker.name.isNotEmpty ? worker.name[0].toUpperCase() : 'W',
                    style: const TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(worker.name),
                subtitle: Text(worker.phone ?? 'No phone'),
                onTap: () async {
                  Navigator.pop(dialogContext);

                  final conversation =
                      await chatService.getOrCreateConversation(
                    currentUserId: currentUser.uid,
                    currentUserName: currentUser.name,
                    otherUserId: worker.uid,
                    otherUserName: worker.name,
                  );

                  if (conversation != null && mounted) {
                    context.push('/chat/${conversation.id}');
                  }
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
        ],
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
          UiHelpers.showSnackBar(context, 'Task deleted');
        }
      } catch (e) {
        if (mounted) {
          UiHelpers.showSnackBar(context, 'Failed to delete task',
              isError: true);
        }
      }
    }
  }

  Future<void> _showCreateUserDialog() async {
    final authService = context.read<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final user = authService.currentUserModel;

    if (user != null && user.isAdmin) {
      final workers = await firestoreService.getWorkers(adminId: user.uid);
      final maxWorkers = user.subscriptionFeatures.maxWorkers;

      if (maxWorkers != -1 && workers.length >= maxWorkers) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.warning_amber, color: Colors.orange),
                  SizedBox(width: 12),
                  Text('Worker Limit Reached'),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your ${user.subscriptionInfo.name} plan allows up to $maxWorkers workers.',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You currently have ${workers.length} workers.',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Upgrade your plan to add more workers.',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    context.push('/subscription');
                  },
                  child: const Text('Upgrade Plan'),
                ),
              ],
            ),
          );
        }
        return;
      }
    }

    showDialog(
      context: context,
      builder: (context) => const CreateUserDialog(),
    );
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

class UserManagementContent extends StatelessWidget {
  const UserManagementContent({super.key});

  @override
  Widget build(BuildContext context) {
    final firestoreService = context.read<FirestoreService>();
    final authService = context.read<AuthService>();
    final adminId = authService.currentUserModel?.uid;

    return StreamBuilder<List<UserModel>>(
      stream: firestoreService.usersStream(adminId: adminId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Loading users...');
        }

        final users = snapshot.data ?? [];

        if (users.isEmpty) {
          return const EmptyStateWidget(
            icon: Icons.people,
            title: 'No users found',
          );
        }

        return Padding(
          padding: const EdgeInsets.all(24),
          child: Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Name')),
                  DataColumn(label: Text('Contact')),
                  DataColumn(label: Text('Role')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Created')),
                  DataColumn(label: Text('Actions')),
                ],
                rows: users.map((user) {
                  return DataRow(
                    cells: [
                      DataCell(Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor:
                                AppTheme.primaryColor.withValues(alpha: 0.2),
                            child: Text(
                              user.name.isNotEmpty
                                  ? user.name[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                color: AppTheme.primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(user.name),
                        ],
                      )),
                      DataCell(Text(user.email ?? user.phone ?? '-')),
                      DataCell(_buildRoleBadge(user.role)),
                      DataCell(_buildStatusBadge(user.status)),
                      DataCell(Text(DateHelpers.formatDate(user.createdAt))),
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (user.isWorker)
                            IconButton(
                              icon: const Icon(Icons.lock_reset,
                                  size: 20, color: AppTheme.primaryColor),
                              tooltip: 'Reset PIN',
                              onPressed: () =>
                                  _showResetPinDialog(context, user),
                            ),
                          IconButton(
                            icon: Icon(
                              user.isActive ? Icons.block : Icons.check_circle,
                              size: 20,
                              color: user.isActive
                                  ? Colors.orange
                                  : AppTheme.successColor,
                            ),
                            tooltip: user.isActive ? 'Deactivate' : 'Activate',
                            onPressed: () => _toggleUserStatus(context, user),
                          ),
                          IconButton(
                            icon: Icon(Icons.delete_outline,
                                size: 20, color: Colors.red.shade400),
                            tooltip: 'Delete',
                            onPressed: () => _deleteUser(context, user),
                          ),
                        ],
                      )),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildRoleBadge(String role) {
    Color color;
    switch (role) {
      case 'admin':
        color = Colors.red;
        break;
      case 'manager':
        color = Colors.purple;
        break;
      default:
        color = AppTheme.primaryColor;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        role.toUpperCase(),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final isActive = status == 'active';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isActive
            ? AppTheme.successColor.withValues(alpha: 0.1)
            : Colors.grey.shade200,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: isActive ? AppTheme.successColor : Colors.grey,
          fontWeight: FontWeight.w500,
          fontSize: 11,
        ),
      ),
    );
  }

  Future<void> _toggleUserStatus(BuildContext context, UserModel user) async {
    final newStatus = user.isActive ? 'inactive' : 'active';
    final actionText = newStatus == 'active' ? 'activate' : 'deactivate';

    final confirmed = await UiHelpers.showConfirmDialog(
      context,
      title:
          '${actionText.substring(0, 1).toUpperCase()}${actionText.substring(1)} User',
      message: 'Are you sure you want to $actionText "${user.name}"?',
      confirmText:
          actionText.substring(0, 1).toUpperCase() + actionText.substring(1),
      confirmColor:
          newStatus == 'active' ? AppTheme.successColor : Colors.orange,
    );

    if (confirmed != true) return;

    try {
      await context
          .read<FirestoreService>()
          .updateUser(user.uid, {'status': newStatus});
      if (context.mounted) {
        UiHelpers.showSnackBar(
          context,
          'User ${newStatus == 'active' ? 'activated' : 'deactivated'}',
        );
      }
    } catch (e) {
      if (context.mounted) {
        UiHelpers.showSnackBar(context, 'Failed to update user', isError: true);
      }
    }
  }

  Future<void> _deleteUser(BuildContext context, UserModel user) async {
    final confirmed = await UiHelpers.showConfirmDialog(
      context,
      title: 'Delete User',
      message: 'Are you sure you want to delete "${user.name}"?',
      confirmText: 'Delete',
      confirmColor: Colors.red,
    );

    if (confirmed == true && context.mounted) {
      try {
        await context.read<FirestoreService>().deleteUser(user.uid);
        if (context.mounted) {
          UiHelpers.showSnackBar(context, 'User deleted');
        }
      } catch (e) {
        if (context.mounted) {
          UiHelpers.showSnackBar(context, 'Failed to delete user',
              isError: true);
        }
      }
    }
  }

  Future<void> _showResetPinDialog(BuildContext context, UserModel user) async {
    final pinController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isLoading = false;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Row(
                children: [
                  const Icon(Icons.lock_reset, color: AppTheme.primaryColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Reset PIN'),
                        Text(
                          user.name,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enter a new 4-6 digit PIN for this worker.',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: pinController,
                      keyboardType: TextInputType.number,
                      obscureText: true,
                      maxLength: 6,
                      decoration: const InputDecoration(
                        labelText: 'New PIN',
                        hintText: 'Enter 4-6 digit PIN',
                        prefixIcon: Icon(Icons.pin),
                        counterText: '',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'PIN is required';
                        }
                        if (v.length < 4 || v.length > 6) {
                          return 'PIN must be 4-6 digits';
                        }
                        if (!RegExp(r'^\d+$').hasMatch(v)) {
                          return 'PIN must contain only numbers';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isLoading
                      ? null
                      : () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  onPressed: isLoading
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;

                          setDialogState(() => isLoading = true);

                          try {
                            final newPin = pinController.text.trim();
                            final pinHash =
                                sha256.convert(utf8.encode(newPin)).toString();

                            await ctx.read<FirestoreService>().updateUser(
                              user.uid,
                              {
                                'pinHash': pinHash,
                                'failedLoginAttempts': 0,
                                'lockedUntil': null,
                              },
                            );

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } catch (e) {
                            setDialogState(() => isLoading = false);
                            if (dialogContext.mounted) {
                              ScaffoldMessenger.of(dialogContext).showSnackBar(
                                SnackBar(
                                    content: Text('Failed to reset PIN: $e')),
                              );
                            }
                          }
                        },
                  icon: isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check),
                  label: const Text('Reset PIN'),
                ),
              ],
            );
          },
        );
      },
    );

    pinController.dispose();

    if (result == true && context.mounted) {
      UiHelpers.showSnackBar(
          context, 'PIN reset successfully for ${user.name}');
    }
  }
}

class CreateUserDialog extends StatefulWidget {
  const CreateUserDialog({super.key});

  @override
  State<CreateUserDialog> createState() => _CreateUserDialogState();
}

class _CreateUserDialogState extends State<CreateUserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _pinController = TextEditingController();
  String _selectedRole = 'worker';
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  bool get _isWorkerRole => _selectedRole == 'worker';

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Create New User'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: _selectedRole,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: const [
                    DropdownMenuItem(
                        value: 'worker',
                        child: Text('Worker (Phone + PIN Login)')),
                    DropdownMenuItem(
                        value: 'manager', child: Text('Manager (Email Login)')),
                  ],
                  onChanged: (v) => setState(() => _selectedRole = v!),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (v) => v?.isEmpty == true ? 'Required' : null,
                ),
                const SizedBox(height: 16),
                if (_isWorkerRole) ...[
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number (with country code)',
                      hintText: '+919876543210',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Phone number is required';
                      }
                      if (!v.startsWith('+')) {
                        return 'Include country code (e.g., +91)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _pinController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'PIN (4-6 digits)',
                      hintText: 'Enter 4-6 digit PIN',
                      counterText: '',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'PIN is required';
                      }
                      if (v.length < 4 || v.length > 6) {
                        return 'PIN must be 4-6 digits';
                      }
                      if (!RegExp(r'^\d+$').hasMatch(v)) {
                        return 'PIN must contain only numbers';
                      }
                      return null;
                    },
                  ),
                ] else ...[
                  TextFormField(
                    controller: _emailController,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: ValidationHelpers.validateEmail,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    decoration: const InputDecoration(labelText: 'Password'),
                    obscureText: true,
                    validator: ValidationHelpers.validatePassword,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _createUser,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Create'),
        ),
      ],
    );
  }

  Future<void> _createUser() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    bool success = false;
    String? errorMsg;

    try {
      final authService = context.read<AuthService>();
      final currentAdmin = authService.currentUserModel;
      final adminId = currentAdmin?.uid;

      debugPrint('CreateUser: Current admin UID = $adminId');
      debugPrint('CreateUser: Current admin name = ${currentAdmin?.name}');

      if (_isWorkerRole) {
        // Workers: Create directly in Firestore with phone number and PIN
        final firestoreService = context.read<FirestoreService>();
        final phone = _phoneController.text.trim();
        final pin = _pinController.text.trim();

        // Hash the PIN using SHA-256
        final pinHash = sha256.convert(utf8.encode(pin)).toString();

        // Generate a unique ID for the worker
        final workerId = 'worker_${DateTime.now().millisecondsSinceEpoch}';

        final worker = UserModel(
          uid: workerId,
          name: _nameController.text.trim(),
          phone: phone,
          role: 'worker',
          managerId: adminId,
          adminId: adminId,
          createdAt: DateTime.now(),
          status: 'active',
          pinHash: pinHash,
        );

        debugPrint('CreateUser: Creating worker with adminId = $adminId');
        debugPrint('CreateUser: Worker data = ${worker.toFirestore()}');

        await firestoreService.createUser(worker);
        success = true;
      } else {
        // Manager: Create with email/password via Firebase Auth
        success = await authService.createUserWithEmailPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          name: _nameController.text.trim(),
          role: _selectedRole,
          adminId: adminId,
        );
        if (!success) {
          errorMsg = authService.error;
        }
      }
    } catch (e) {
      errorMsg = e.toString();
    }

    if (mounted) {
      setState(() => _isLoading = false);
      if (success) {
        Navigator.pop(context);
        UiHelpers.showSnackBar(context, 'User created successfully');
      } else {
        UiHelpers.showSnackBar(
          context,
          errorMsg ?? 'Failed to create user',
          isError: true,
        );
      }
    }
  }
}
