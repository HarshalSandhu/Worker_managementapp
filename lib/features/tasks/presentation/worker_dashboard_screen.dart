import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../services/auth_service.dart';
import '../../../services/firestore_service.dart';
import '../../../services/chat_service.dart';
import '../../../services/scheduling_service.dart';
import '../domain/task_model.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/providers/theme_provider.dart';
import '../../chat/domain/conversation_model.dart';
import '../../auth/domain/user_model.dart';
import '../../defects/domain/defect_model.dart';
import '../../../core/providers/locale_provider.dart';
import '../../../l10n/app_localizations.dart';

class WorkerDashboardScreen extends StatefulWidget {
  const WorkerDashboardScreen({super.key});

  @override
  State<WorkerDashboardScreen> createState() => _WorkerDashboardScreenState();
}

class _WorkerDashboardScreenState extends State<WorkerDashboardScreen> {
  int _selectedIndex = 0;
  int _selectedTaskTab = 0; // 0 = Pending, 1 = Completed, 2 = Checked
  int _unreadMessageCount = 0;
  StreamSubscription<int>? _unreadCountSubscription;

  @override
  void initState() {
    super.initState();
    _initUnreadCount();
    _activateScheduledTasks();
  }

  Future<void> _activateScheduledTasks() async {
    if (!mounted) return;
    try {
      final schedulingService = SchedulingService();
      final count = await schedulingService.activateScheduledTasks();
      debugPrint('WorkerDashboard: Activated $count scheduled tasks');
    } catch (e) {
      debugPrint('WorkerDashboard: Error activating scheduled tasks: $e');
    }
  }

  @override
  void dispose() {
    _unreadCountSubscription?.cancel();
    super.dispose();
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
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localeProvider = context.watch<LocaleProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(_selectedIndex == 0
            ? l10n.myTasks
            : _selectedIndex == 1
                ? l10n.myTickets
                : _selectedIndex == 2
                    ? l10n.messages
                    : l10n.profile),
        actions: [
          IconButton(
            icon: Icon(
              localeProvider.isHindi ? Icons.translate : Icons.language,
            ),
            tooltip: l10n.language,
            onPressed: () => context.push('/language-settings'),
          ),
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
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'logout') {
                _handleLogout();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    const Icon(Icons.logout, color: Colors.red),
                    const SizedBox(width: 8),
                    Text(l10n.logout,
                        style: const TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          _buildTasksView(),
          _buildTicketsView(),
          _buildMessagesView(),
          _buildProfileView(),
        ],
      ),
      floatingActionButton: _selectedIndex == 1
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/report-defect'),
              tooltip: l10n.raiseTicket,
              icon: const Icon(Icons.add),
              label: Text(l10n.raiseTicket),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.task_outlined),
            selectedIcon: const Icon(Icons.task),
            label: l10n.myTasks,
          ),
          NavigationDestination(
            icon: const Icon(Icons.warning_outlined),
            selectedIcon: const Icon(Icons.warning),
            label: l10n.myTickets,
          ),
          NavigationDestination(
            icon: const Icon(Icons.chat_outlined),
            selectedIcon: const Icon(Icons.chat),
            label: l10n.messages,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outlined),
            selectedIcon: const Icon(Icons.person),
            label: l10n.profile,
          ),
        ],
      ),
    );
  }

  Widget _buildTasksView() {
    final authService = context.watch<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final l10n = AppLocalizations.of(context)!;
    final currentUser = authService.currentUserModel;

    if (currentUser == null) {
      return const Center(child: Text('User not found'));
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedTaskTab = 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _selectedTaskTab == 0
                          ? Colors.grey.shade700
                          : Colors.grey.shade200,
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(8),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        'Pending',
                        style: TextStyle(
                          color: _selectedTaskTab == 0
                              ? Colors.white
                              : Colors.grey.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedTaskTab = 1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    color: Colors.transparent,
                    child: Center(
                      child: Text(
                        'Completed',
                        style: TextStyle(
                          color: _selectedTaskTab == 1
                              ? Colors.white
                              : Colors.grey.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedTaskTab = 2),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _selectedTaskTab == 2
                          ? AppTheme.primaryColor
                          : Colors.grey.shade200,
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(8),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        'Checked',
                        style: TextStyle(
                          color: _selectedTaskTab == 2
                              ? Colors.white
                              : Colors.grey.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<TaskModel>>(
            stream: firestoreService.tasksStream(workerName: currentUser.name),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingWidget(message: 'Loading tasks...');
              }

              if (snapshot.hasError) {
                return AppErrorWidget(
                  message: 'Failed to load tasks',
                  onRetry: () => setState(() {}),
                );
              }

              var tasks = snapshot.data ?? [];

              tasks = tasks.where((t) => t.status != 'scheduled').toList();

              if (_selectedTaskTab == 0) {
                tasks = tasks.where((t) => t.status == 'pending').toList();
              } else if (_selectedTaskTab == 1) {
                tasks = tasks.where((t) => t.status == 'completed').toList();
              } else {
                tasks = tasks.where((t) => t.status == 'checked').toList();
              }

              tasks.sort((a, b) {
                // First sort by status: pending first, then completed, then checked
                final statusOrder = {
                  'pending': 0,
                  'completed': 1,
                  'checked': 2,
                };
                final aOrder = statusOrder[a.status] ?? 3;
                final bOrder = statusOrder[b.status] ?? 3;
                if (aOrder != bOrder) return aOrder.compareTo(bOrder);

                // Then by priority
                final priorityCompare =
                    b.priorityValue.compareTo(a.priorityValue);
                if (priorityCompare != 0) return priorityCompare;
                return a.priorityOrder.compareTo(b.priorityOrder);
              });

              if (tasks.isEmpty) {
                return EmptyStateWidget(
                  icon: Icons.task_alt,
                  title: _selectedTaskTab == 0
                      ? 'No active tasks'
                      : 'No completed tasks',
                  subtitle: _selectedTaskTab == 0
                      ? 'You have no pending or in-progress tasks'
                      : 'Completed tasks will appear here',
                );
              }

              return RefreshIndicator(
                onRefresh: () async {
                  setState(() {});
                },
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    return _buildTaskCard(tasks[index]);
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTaskCard(TaskModel task) {
    final statusColor = TaskStatusColors.getBackgroundColor(task.status);
    final statusIcon = TaskStatusColors.getStatusIcon(task.status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: task.isCompleted ? 2 : 4,
      shadowColor: statusColor.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              statusColor,
              statusColor.withValues(alpha: 0.85),
            ],
          ),
        ),
        child: InkWell(
          onTap: () => context.push('/task/${task.id}'),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        statusIcon,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.title,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              decoration: task.isCompleted
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: Colors.white,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            task.status.replaceAll('_', ' ').toUpperCase(),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.9),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            task.isHighPriority
                                ? Icons.keyboard_double_arrow_up
                                : task.isMediumPriority
                                    ? Icons.remove
                                    : Icons.keyboard_double_arrow_down,
                            size: 16,
                            color: task.isHighPriority
                                ? AppTheme.errorColor
                                : task.isMediumPriority
                                    ? AppTheme.warningColor
                                    : AppTheme.successColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            task.priority[0].toUpperCase() +
                                task.priority.substring(1),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: task.isHighPriority
                                  ? AppTheme.errorColor
                                  : task.isMediumPriority
                                      ? AppTheme.warningColor
                                      : AppTheme.successColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (task.description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      task.description,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.95),
                        fontSize: 14,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.person,
                        size: 14, color: Colors.white.withValues(alpha: 0.8)),
                    const SizedBox(width: 4),
                    Text(
                      'By: ${task.assignerName ?? task.adminName ?? 'Admin'}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (task.priorityOrder > 0) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Order #${task.priorityOrder}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    const Spacer(),
                    if (task.deadline != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: task.isOverdue
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              task.isOverdue
                                  ? Icons.warning_amber
                                  : Icons.schedule,
                              size: 14,
                              color: task.isOverdue
                                  ? AppTheme.errorColor
                                  : Colors.white,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              task.isOverdue
                                  ? 'OVERDUE'
                                  : DateHelpers.formatDate(task.deadline!),
                              style: TextStyle(
                                fontSize: 12,
                                color: task.isOverdue
                                    ? AppTheme.errorColor
                                    : Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return NavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: (index) {
        setState(() => _selectedIndex = index);
      },
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.task_outlined),
          selectedIcon: Icon(Icons.task),
          label: 'Tasks',
        ),
        const NavigationDestination(
          icon: Icon(Icons.confirmation_number_outlined),
          selectedIcon: Icon(Icons.confirmation_number),
          label: 'Tickets',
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
        const NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }

  Widget _buildTicketsView() {
    final authService = context.watch<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final currentUser = authService.currentUserModel;

    if (currentUser == null) {
      return const Center(child: Text('User not found'));
    }

    return StreamBuilder<List<DefectModel>>(
      stream: firestoreService.defectsByWorkerStream(currentUser.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Loading tickets...');
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final tickets = snapshot.data ?? [];

        if (tickets.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.confirmation_number_outlined,
                    size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text('No tickets raised',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600])),
                const SizedBox(height: 8),
                Text('Tap + to raise a ticket',
                    style: TextStyle(color: Colors.grey[500])),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: tickets.length,
          itemBuilder: (context, index) {
            final ticket = tickets[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: ticket.isPending
                      ? Colors.orange
                      : ticket.isResolved
                          ? Colors.green
                          : Colors.red,
                  child: Icon(
                    ticket.isPending
                        ? Icons.pending
                        : ticket.isResolved
                            ? Icons.check_circle
                            : Icons.cancel,
                    color: Colors.white,
                  ),
                ),
                title: Text(
                  ticket.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (ticket.taskTitle != null)
                      Text('Task: ${ticket.taskTitle}',
                          style: const TextStyle(fontSize: 12)),
                    Text(
                      DateHelpers.formatDate(ticket.createdAt),
                      style: const TextStyle(fontSize: 12),
                    ),
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: ticket.isPending
                            ? Colors.orange.withOpacity(0.1)
                            : ticket.isResolved
                                ? Colors.green.withOpacity(0.1)
                                : Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        ticket.status.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: ticket.isPending
                              ? Colors.orange
                              : ticket.isResolved
                                  ? Colors.green
                                  : Colors.red,
                        ),
                      ),
                    ),
                  ],
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/defect/${ticket.id}'),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMessagesView() {
    final chatService = context.read<ChatService>();
    final authService = context.watch<AuthService>();
    final currentUser = authService.currentUserModel;

    if (currentUser == null) {
      return const Center(child: Text('User not found'));
    }

    return StreamBuilder<List<ConversationModel>>(
      stream: chatService.getConversationsStream(currentUser.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingWidget(message: 'Loading messages...');
        }

        final conversations = snapshot.data ?? [];

        if (conversations.isEmpty) {
          return _buildEmptyMessagesState(currentUser);
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: conversations.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            final conversation = conversations[index];
            return _buildConversationTile(conversation, currentUser);
          },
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
            'No messages yet',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.grey[600],
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your admin will contact you here',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                ),
          ),
          const SizedBox(height: 24),
          if (currentUser.managerId != null)
            ElevatedButton.icon(
              onPressed: () => _startConversationWithManager(currentUser),
              icon: const Icon(Icons.chat),
              label: const Text('Message Admin'),
            ),
        ],
      ),
    );
  }

  Widget _buildConversationTile(
      ConversationModel conversation, UserModel currentUser) {
    final otherName = conversation.getOtherParticipantName(currentUser.uid);
    final unreadCount = conversation.getUnreadCountForUser(currentUser.uid);
    final hasUnread = unreadCount > 0;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: AppTheme.primaryColor,
        child: Text(
          otherName.isNotEmpty ? otherName[0].toUpperCase() : '?',
          style:
              const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              otherName,
              style: TextStyle(
                fontWeight: hasUnread ? FontWeight.bold : FontWeight.normal,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          if (hasUnread) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
        ],
      ),
      subtitle: conversation.lastMessage != null
          ? Text(
              conversation.lastMessage!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: hasUnread ? FontWeight.w500 : FontWeight.normal,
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
      return '${time.day}/${time.month}';
    }
  }

  Future<void> _startConversationWithManager(UserModel currentUser) async {
    final firestoreService = context.read<FirestoreService>();
    final chatService = context.read<ChatService>();

    if (currentUser.managerId == null) {
      UiHelpers.showSnackBar(context, 'No manager assigned', isError: true);
      return;
    }

    try {
      final manager = await firestoreService.getUser(currentUser.managerId!);
      if (manager == null) {
        if (mounted) {
          UiHelpers.showSnackBar(context, 'Manager not found', isError: true);
        }
        return;
      }

      final conversation = await chatService.getOrCreateConversation(
        currentUserId: currentUser.uid,
        currentUserName: currentUser.name,
        otherUserId: manager.uid,
        otherUserName: manager.name,
      );

      if (conversation != null && mounted) {
        context.push('/chat/${conversation.id}');
      }
    } catch (e) {
      if (mounted) {
        UiHelpers.showSnackBar(context, 'Failed to start conversation',
            isError: true);
      }
    }
  }

  Widget _buildProfileView() {
    final authService = context.watch<AuthService>();
    final user = authService.currentUserModel;

    if (user == null) {
      return const Center(child: Text('User not found'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 24),
          CircleAvatar(
            radius: 50,
            backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
            child: Text(
              user.name.isNotEmpty ? user.name[0].toUpperCase() : 'W',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            user.name,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            user.phone ?? user.email ?? '',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Chip(
            label: Text(
              user.role.toUpperCase(),
              style: const TextStyle(fontSize: 12),
            ),
            backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
            labelStyle: TextStyle(color: AppTheme.primaryColor),
          ),
          const SizedBox(height: 32),
          _buildProfileStats(),
          const SizedBox(height: 32),
          _buildProfileActions(),
        ],
      ),
    );
  }

  Widget _buildProfileStats() {
    final authService = context.watch<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final userId = authService.currentUserModel?.uid;

    if (userId == null) return const SizedBox.shrink();

    return FutureBuilder<Map<String, dynamic>>(
      future: firestoreService.getWorkerPerformance(userId),
      builder: (context, snapshot) {
        final stats = snapshot.data ??
            {
              'totalTasks': 0,
              'completed': 0,
              'pending': 0,
              'inProgress': 0,
            };

        return Wrap(
          alignment: WrapAlignment.spaceEvenly,
          spacing: 16,
          runSpacing: 16,
          children: [
            _buildStatItem('Total', stats['totalTasks'].toString()),
            _buildStatItem('Completed', stats['completed'].toString()),
            _buildStatItem('Pending', stats['pending'].toString()),
            _buildStatItem('In Progress', stats['inProgress'].toString()),
          ],
        );
      },
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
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

  Widget _buildProfileActions() {
    final themeProvider = context.watch<ThemeProvider>();

    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.confirmation_number_outlined),
          title: const Text('My Tickets'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/my-defects'),
        ),
        const Divider(),
        ListTile(
          leading: Icon(
            themeProvider.themeMode == ThemeMode.dark
                ? Icons.light_mode
                : Icons.dark_mode,
          ),
          title: Text(
            themeProvider.themeMode == ThemeMode.dark
                ? 'Light Mode'
                : 'Dark Mode',
          ),
          onTap: () => themeProvider.toggleTheme(),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.notifications_outlined),
          title: const Text('Notifications'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/notifications'),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.red),
          title: const Text('Logout', style: TextStyle(color: Colors.red)),
          onTap: _handleLogout,
        ),
      ],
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
