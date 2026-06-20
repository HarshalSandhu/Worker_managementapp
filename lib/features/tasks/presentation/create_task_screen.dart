import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:photo_view/photo_view.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../services/auth_service.dart';
import '../../../services/firestore_service.dart';
import '../../../services/storage_service.dart';
import '../domain/task_model.dart';
import '../../../features/auth/domain/user_model.dart';
import '../../../features/defects/domain/defect_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/constants/app_constants.dart';

class CreateTaskScreen extends StatefulWidget {
  final String? taskId;
  final String? preSelectedDefectId;

  const CreateTaskScreen({super.key, this.taskId, this.preSelectedDefectId});

  @override
  State<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends State<CreateTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _selectedPriority = 'medium';
  int _priorityOrder = 0;
  String? _selectedWorkerName;
  String? _selectedAssignerId;
  String? _selectedAssignerName;
  DateTime? _selectedDeadline;
  List<PlatformFile> _selectedFiles = [];
  List<TaskAttachment> _existingAttachments = [];
  bool _isLoading = false;
  bool _isEditMode = false;
  TaskModel? _existingTask;

  bool _limitExceeded = false;
  String _limitMessage = '';

  // Scheduling fields
  bool _isScheduled = false;
  DateTime? _scheduledAt;
  bool _isRecurring = false;
  String _recurringType = 'daily';
  DateTime? _recurringEndDate;

  // Ticket linking field
  String? _selectedDefectId;
  List<DefectModel> _availableDefects = [];
  bool _isTicketLocked = false;

  @override
  void initState() {
    super.initState();
    if (widget.taskId != null) {
      _isEditMode = true;
      _loadExistingTask();
    } else {
      _checkTaskLimit();
      _loadAvailableDefects();
    }

    // Handle pre-selected defect from route (locked)
    if (widget.preSelectedDefectId != null) {
      _selectedDefectId = widget.preSelectedDefectId;
      _isTicketLocked = true;
    }

    // Auto-select current user as assigner if admin/manager
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final currentUser = context.read<AuthService>().currentUserModel;
      if (currentUser != null &&
          (currentUser.isAdmin || currentUser.isManager)) {
        setState(() {
          _selectedAssignerId = currentUser.uid;
          _selectedAssignerName = currentUser.name;
        });
      }
    });
  }

  Future<void> _loadAvailableDefects() async {
    final authService = context.read<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final currentUser = authService.currentUserModel;

    if (currentUser != null && (currentUser.isAdmin || currentUser.isManager)) {
      final adminId =
          currentUser.isAdmin ? currentUser.uid : (currentUser.adminId ?? '');
      final defects = await firestoreService.getDefectsForAdmin(adminId);
      final activeDefects =
          defects.where((d) => d.status == 'pending').toList();
      if (mounted) {
        setState(() {
          _availableDefects = activeDefects;
        });
      }
    }
  }

  Future<void> _checkTaskLimit() async {
    final authService = context.read<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final user = authService.currentUserModel;

    if (user != null && (user.isAdmin || user.isManager)) {
      final adminId = user.isAdmin ? user.uid : user.adminId;
      final tasks = await firestoreService.getTasks(adminId: adminId);
      final maxTasks = user.subscriptionFeatures.maxTasks;

      if (maxTasks != -1 && tasks.length >= maxTasks) {
        setState(() {
          _limitExceeded = true;
          _limitMessage =
              'Your ${user.subscriptionInfo.name} plan allows up to $maxTasks tasks. You currently have ${tasks.length} tasks.';
        });
      }
    }
  }

  Future<void> _loadExistingTask() async {
    setState(() => _isLoading = true);

    final task = await context.read<FirestoreService>().getTask(widget.taskId!);

    if (task != null) {
      _existingTask = task;
      _titleController.text = task.title;
      _descriptionController.text = task.description;
      _selectedPriority = task.priority;
      _priorityOrder = task.priorityOrder;
      _selectedWorkerName = task.workerName;
      _selectedDeadline = task.deadline;
      _existingAttachments = List.from(task.attachments);
      _isScheduled = task.scheduledAt != null;
      _scheduledAt = task.scheduledAt;
      _isRecurring = task.isRecurring;
      _recurringType = task.recurringType ?? 'daily';
      _recurringEndDate = task.recurringEndDate;
      _selectedAssignerId = task.assignerId;
      _selectedAssignerName = task.assignerName;
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWideScreen = screenWidth > 800;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Task' : 'Create Task'),
        actions: [
          if (_isEditMode)
            TextButton.icon(
              onPressed: _isLoading ? null : _deleteTask,
              icon: const Icon(Icons.delete, color: Colors.red),
              label: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
        ],
      ),
      body: _isLoading && _isEditMode
          ? const Center(child: CircularProgressIndicator())
          : _limitExceeded
              ? _buildLimitExceededView()
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: isWideScreen ? 700 : double.infinity,
                      ),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildTitleField(),
                            const SizedBox(height: 20),
                            _buildDescriptionField(),
                            const SizedBox(height: 20),
                            _buildWorkerDropdown(),
                            const SizedBox(height: 20),
                            _buildAssignerDropdown(),
                            const SizedBox(height: 20),
                            _buildTicketLinkingSection(),
                            const SizedBox(height: 20),
                            _buildSchedulingSection(),
                            const SizedBox(height: 20),
                            _buildPrioritySelector(),
                            const SizedBox(height: 20),
                            _buildPriorityOrderSelector(),
                            const SizedBox(height: 20),
                            _buildDeadlinePicker(),
                            const SizedBox(height: 20),
                            _buildAttachmentsSection(),
                            const SizedBox(height: 32),
                            _buildSubmitButton(),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
    );
  }

  Widget _buildLimitExceededView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.warning_amber,
                size: 64,
                color: Colors.orange,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Task Limit Reached',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _limitMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => context.push('/subscription'),
              icon: const Icon(Icons.upgrade),
              label: const Text('Upgrade Plan'),
              style: ElevatedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Go Back'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Task Title *',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _titleController,
          decoration: const InputDecoration(
            hintText: 'Enter task title',
          ),
          validator: (value) =>
              ValidationHelpers.validateRequired(value, 'Title'),
        ),
      ],
    );
  }

  Widget _buildDescriptionField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Description',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _descriptionController,
          decoration: const InputDecoration(
            hintText: 'Enter task description',
            alignLabelWithHint: true,
          ),
          maxLines: 4,
        ),
      ],
    );
  }

  Widget _buildWorkerDropdown() {
    final authService = context.watch<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final currentUser = authService.currentUserModel;
    final managerId = currentUser?.uid;
    final adminId =
        currentUser?.isAdmin == true ? currentUser?.uid : currentUser?.adminId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Assign To *',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        StreamBuilder<List<UserModel>>(
          stream: firestoreService.workersStream(
              managerId: currentUser?.isManager == true ? managerId : null,
              adminId: adminId),
          builder: (context, snapshot) {
            final workers = snapshot.data ?? [];

            return DropdownButtonFormField<String>(
              value: _selectedWorkerName,
              decoration: const InputDecoration(
                hintText: 'Select a worker',
              ),
              items: workers.map((worker) {
                return DropdownMenuItem(
                  value: worker.name,
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor:
                            AppTheme.primaryColor.withValues(alpha: 0.2),
                        child: Text(
                          worker.name.isNotEmpty
                              ? worker.name[0].toUpperCase()
                              : 'W',
                          style: const TextStyle(
                            color: AppTheme.primaryColor,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(worker.name),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (value) {
                setState(() => _selectedWorkerName = value);
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please select a worker';
                }
                return null;
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildAssignerDropdown() {
    final authService = context.watch<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final currentUser = authService.currentUserModel;
    final adminId =
        currentUser?.isAdmin == true ? currentUser?.uid : currentUser?.adminId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Assigned By',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        StreamBuilder<List<UserModel>>(
          stream: firestoreService.usersStream(
            role: 'admin',
            adminId: adminId,
          ),
          builder: (context, snapshot) {
            final admins = snapshot.data ?? [];
            final allAssigners =
                currentUser?.isAdmin == true || currentUser?.isManager == true
                    ? [
                        currentUser!,
                        ...admins.where((a) => a.uid != currentUser!.uid)
                      ]
                    : admins;

            return DropdownButtonFormField<String>(
              value: _selectedAssignerId,
              decoration: const InputDecoration(
                hintText: 'Who is assigning this task?',
              ),
              items: allAssigners.map((user) {
                return DropdownMenuItem(
                  value: user.uid,
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor:
                            AppTheme.primaryColor.withValues(alpha: 0.2),
                        child: Text(
                          user.name.isNotEmpty
                              ? user.name[0].toUpperCase()
                              : 'A',
                          style: const TextStyle(
                            color: AppTheme.primaryColor,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.name),
                          Text(
                            user.role.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  final selected =
                      allAssigners.firstWhere((u) => u.uid == value);
                  setState(() {
                    _selectedAssignerId = value;
                    _selectedAssignerName = selected.name;
                  });
                }
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildTicketLinkingSection() {
    final authService = context.watch<AuthService>();
    final currentUser = authService.currentUserModel;

    if (currentUser == null ||
        (!currentUser.isAdmin && !currentUser.isManager)) {
      return const SizedBox.shrink();
    }

    // If ticket is locked, show read-only display
    if (_isTicketLocked && _selectedDefectId != null) {
      final linkedDefect =
          _availableDefects.where((d) => d.id == _selectedDefectId).firstOrNull;

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.indigo.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.indigo.shade300,
            width: 1.5,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.link,
                  size: 18,
                  color: Colors.indigo.shade700,
                ),
                const SizedBox(width: 8),
                Text(
                  'Linked Ticket',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: Colors.indigo.shade700,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.indigo.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock, size: 12, color: Colors.indigo.shade700),
                      const SizedBox(width: 4),
                      Text(
                        'Locked',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.indigo.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.indigo.shade200,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.indigo,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.warning_amber_rounded,
                        color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          linkedDefect?.description ?? 'Ticket',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: Colors.indigo.shade900,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Reported by: ${linkedDefect?.reportedByName ?? "Unknown"} • ${linkedDefect != null ? "${linkedDefect.createdAt.day}/${linkedDefect.createdAt.month}/${linkedDefect.createdAt.year}" : ""}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.indigo.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Cannot be changed - linked to ticket',
              style: TextStyle(
                fontSize: 11,
                color: Colors.indigo.shade500,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      );
    }

    // Normal dropdown when not locked
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Link to Ticket (Optional)',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
        const SizedBox(height: 8),
        const Text(
          'Associate this task with a ticket',
          style: TextStyle(color: Colors.grey, fontSize: 12),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String?>(
          value: _selectedDefectId,
          decoration: const InputDecoration(
            hintText: 'Select a ticket (optional)',
            border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          items: [
            const DropdownMenuItem<String?>(
              value: null,
              child: Text('No ticket selected'),
            ),
            ..._availableDefects.map((defect) => DropdownMenuItem<String?>(
                  value: defect.id,
                  child: Text(
                    defect.description.length > 50
                        ? '${defect.description.substring(0, 50)}...'
                        : defect.description,
                    overflow: TextOverflow.ellipsis,
                  ),
                )),
          ],
          onChanged: (value) {
            setState(() => _selectedDefectId = value);
          },
        ),
      ],
    );
  }

  Widget _buildSchedulingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Schedule Task',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
            ),
            const SizedBox(width: 12),
            Switch(
              value: _isScheduled,
              onChanged: (value) {
                setState(() {
                  _isScheduled = value;
                  if (value && _scheduledAt == null) {
                    _scheduledAt = DateTime.now().add(const Duration(days: 1));
                  }
                });
              },
            ),
          ],
        ),
        if (_isScheduled) ...[
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Task will be visible to worker on the scheduled date',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today),
                    title: const Text('Scheduled Date'),
                    subtitle: Text(
                      _scheduledAt != null
                          ? '${_scheduledAt!.day}/${_scheduledAt!.month}/${_scheduledAt!.year} at ${_scheduledAt!.hour}:${_scheduledAt!.minute.toString().padLeft(2, '0')}'
                          : 'Not set',
                    ),
                    trailing: TextButton(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: _scheduledAt ??
                              DateTime.now().add(const Duration(days: 1)),
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                        );
                        if (date != null && mounted) {
                          final time = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay.fromDateTime(
                                _scheduledAt ?? DateTime.now()),
                          );
                          if (time != null) {
                            setState(() {
                              _scheduledAt = DateTime(
                                date.year,
                                date.month,
                                date.day,
                                time.hour,
                                time.minute,
                              );
                            });
                          }
                        }
                      },
                      child: const Text('Change'),
                    ),
                  ),
                  const Divider(),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Recurring Task'),
                    subtitle: const Text('Auto-create task on schedule'),
                    value: _isRecurring,
                    onChanged: (value) {
                      setState(() => _isRecurring = value);
                    },
                  ),
                  if (_isRecurring) ...[
                    const SizedBox(height: 8),
                    const Text('Repeat:',
                        style: TextStyle(fontWeight: FontWeight.w500)),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'daily', label: Text('Daily')),
                        ButtonSegment(value: 'weekly', label: Text('Weekly')),
                        ButtonSegment(value: 'monthly', label: Text('Monthly')),
                      ],
                      selected: {_recurringType},
                      onSelectionChanged: (value) {
                        setState(() => _recurringType = value.first);
                      },
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event_busy),
                      title: const Text('End Date'),
                      subtitle: Text(
                        _recurringEndDate != null
                            ? '${_recurringEndDate!.day}/${_recurringEndDate!.month}/${_recurringEndDate!.year}'
                            : 'Never',
                      ),
                      trailing: TextButton(
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _recurringEndDate ??
                                DateTime.now().add(const Duration(days: 90)),
                            firstDate: _scheduledAt ?? DateTime.now(),
                            lastDate:
                                DateTime.now().add(const Duration(days: 365)),
                          );
                          if (date != null) {
                            setState(() => _recurringEndDate = date);
                          }
                        },
                        child:
                            Text(_recurringEndDate != null ? 'Change' : 'Set'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPrioritySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Priority',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Row(
          children: TaskPriority.all.map((priority) {
            final isSelected = _selectedPriority == priority;
            Color color;
            switch (priority) {
              case 'high':
                color = AppTheme.errorColor;
                break;
              case 'medium':
                color = AppTheme.warningColor;
                break;
              default:
                color = AppTheme.successColor;
            }

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: priority != TaskPriority.all.last ? 12 : 0,
                ),
                child: InkWell(
                  onTap: () => setState(() => _selectedPriority = priority),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: isSelected ? color : color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color:
                            isSelected ? color : color.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          priority == 'high'
                              ? Icons.keyboard_double_arrow_up
                              : priority == 'medium'
                                  ? Icons.remove
                                  : Icons.keyboard_double_arrow_down,
                          color: isSelected ? Colors.white : color,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          TaskPriority.displayName(priority),
                          style: TextStyle(
                            color: isSelected ? Colors.white : color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildPriorityOrderSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Priority Order',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 8),
            Tooltip(
              message:
                  'Tasks with the same priority level will be sorted by this order.\nLower numbers appear first (1 = highest priority within the level).',
              child: Icon(
                Icons.help_outline,
                size: 18,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Order tasks within the same priority level (1 = first, 0 = no specific order)',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Slider(
                value: _priorityOrder.toDouble(),
                min: 0,
                max: 10,
                divisions: 10,
                label: _priorityOrder == 0 ? 'No order' : '#$_priorityOrder',
                onChanged: (value) {
                  setState(() => _priorityOrder = value.round());
                },
              ),
            ),
            const SizedBox(width: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _priorityOrder > 0
                    ? AppTheme.primaryColor.withValues(alpha: 0.1)
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _priorityOrder > 0
                      ? AppTheme.primaryColor.withValues(alpha: 0.3)
                      : Colors.grey.shade300,
                ),
              ),
              child: Text(
                _priorityOrder == 0 ? 'None' : '#$_priorityOrder',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _priorityOrder > 0
                      ? AppTheme.primaryColor
                      : Colors.grey.shade600,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDeadlinePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Deadline',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: _pickDeadline,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  color: Colors.grey.shade600,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _selectedDeadline != null
                        ? DateFormat('EEEE, MMMM d, yyyy - h:mm a')
                            .format(_selectedDeadline!)
                        : 'Select deadline',
                    style: TextStyle(
                      color: _selectedDeadline != null
                          ? Colors.black87
                          : Colors.grey.shade600,
                    ),
                  ),
                ),
                if (_selectedDeadline != null)
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _selectedDeadline = null),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _pickDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate:
          _selectedDeadline ?? DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null && mounted) {
      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(
          _selectedDeadline ?? DateTime.now().add(const Duration(hours: 1)),
        ),
      );

      if (time != null) {
        setState(() {
          _selectedDeadline = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        });
      }
    }
  }

  Widget _buildAttachmentsSection() {
    final storageService = context.read<StorageService>();

    if (!storageService.isStorageEnabled) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            Icon(Icons.cloud_off, color: Colors.grey.shade500),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'File attachments disabled (Firebase Storage not configured)',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Attachments',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            TextButton.icon(
              onPressed: _pickFiles,
              icon: const Icon(Icons.attach_file),
              label: const Text('Add Files'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_existingAttachments.isNotEmpty) ...[
          const Text(
            'Existing attachments:',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _existingAttachments.map((attachment) {
              final isImage = attachment.type == 'image';
              if (isImage) {
                return Stack(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: GestureDetector(
                          onTap: () => _previewNetworkImage(attachment.url),
                          child: CachedNetworkImage(
                            imageUrl: attachment.url,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              color: Colors.grey.shade200,
                              child: const Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => Container(
                              color: Colors.grey.shade200,
                              child: const Icon(Icons.image, size: 32),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: -4,
                      right: -4,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _existingAttachments.remove(attachment);
                          });
                        },
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(4),
                          child: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }
              return Chip(
                avatar: Icon(
                  _getFileIcon(attachment.type),
                  size: 16,
                ),
                label: Text(
                  attachment.name,
                  style: const TextStyle(fontSize: 12),
                ),
                deleteIcon: const Icon(Icons.close, size: 16),
                onDeleted: () {
                  setState(() {
                    _existingAttachments.remove(attachment);
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
        ],
        if (_selectedFiles.isNotEmpty) ...[
          const Text(
            'New attachments:',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _selectedFiles.asMap().entries.map((entry) {
              final index = entry.key;
              final file = entry.value;
              final isImage = ['jpg', 'jpeg', 'png', 'gif', 'webp']
                  .contains((file.extension ?? '').toLowerCase());
              if (isImage && file.bytes != null) {
                return Stack(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: GestureDetector(
                          onTap: () => _previewImage(file.bytes!),
                          child: Image.memory(file.bytes!, fit: BoxFit.cover),
                        ),
                      ),
                    ),
                    Positioned(
                      top: -4,
                      right: -4,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedFiles.removeAt(index);
                          });
                        },
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(4),
                          child: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }
              return Chip(
                avatar: Icon(
                  _getFileIcon(file.extension ?? ''),
                  size: 16,
                ),
                label: Text(
                  file.name,
                  style: const TextStyle(fontSize: 12),
                ),
                deleteIcon: const Icon(Icons.close, size: 16),
                onDeleted: () {
                  setState(() {
                    _selectedFiles.remove(file);
                  });
                },
              );
            }).toList(),
          ),
        ],
        if (_existingAttachments.isEmpty && _selectedFiles.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              border: Border.all(
                color: Colors.grey.shade300,
                style: BorderStyle.solid,
              ),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Icon(Icons.cloud_upload_outlined,
                    size: 48, color: Colors.grey.shade400),
                const SizedBox(height: 8),
                Text(
                  'No attachments',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
      ],
    );
  }

  IconData _getFileIcon(String type) {
    switch (type.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
        return Icons.description;
      case 'xls':
      case 'xlsx':
        return Icons.table_chart;
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
        return Icons.image;
      default:
        return Icons.insert_drive_file;
    }
  }

  Future<void> _pickFiles() async {
    final source = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading:
                    const Icon(Icons.camera_alt, color: AppTheme.primaryColor),
                title: const Text('Take Photo'),
                onTap: () => Navigator.pop(context, 'camera'),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library,
                    color: AppTheme.primaryColor),
                title: const Text('Choose from Gallery'),
                onTap: () => Navigator.pop(context, 'gallery'),
              ),
              ListTile(
                leading:
                    const Icon(Icons.attach_file, color: AppTheme.primaryColor),
                title: const Text('Attach Files'),
                onTap: () => Navigator.pop(context, 'file'),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null) return;

    if (source == 'file') {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: AppConstants.allowedFileExtensions,
        allowMultiple: true,
        withData: true,
      );
      if (result != null) {
        setState(() => _selectedFiles.addAll(result.files));
      }
    } else {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source == 'camera' ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85,
      );
      if (image != null) {
        final bytes = await image.readAsBytes();
        final fileName = image.name;
        final platformFile = PlatformFile(
          name: fileName,
          bytes: bytes,
          size: bytes.length,
          path: image.path,
        );
        setState(() => _selectedFiles.add(platformFile));
      }
    }
  }

  void _previewNetworkImage(String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
          ),
          body: PhotoView(
            imageProvider: CachedNetworkImageProvider(url),
            minScale: PhotoViewComputedScale.contained,
            maxScale: PhotoViewComputedScale.covered * 3,
            backgroundDecoration: const BoxDecoration(color: Colors.black),
            loadingBuilder: (context, event) => const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
            errorBuilder: (context, error, stackTrace) => const Center(
              child: Icon(Icons.broken_image, color: Colors.white, size: 64),
            ),
          ),
        ),
      ),
    );
  }

  void _previewImage(Uint8List bytes) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            PhotoView(
              imageProvider: MemoryImage(bytes),
              minScale: PhotoViewComputedScale.contained,
              maxScale: PhotoViewComputedScale.covered * 3,
              backgroundDecoration: const BoxDecoration(color: Colors.black),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 32),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submitTask,
        child: _isLoading
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(_isEditMode ? 'Update Task' : 'Create Task'),
      ),
    );
  }

  Future<void> _submitTask() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authService = context.read<AuthService>();
      final firestoreService = context.read<FirestoreService>();
      final storageService = context.read<StorageService>();

      final currentUser = authService.currentUserModel!;
      final adminId =
          currentUser.isAdmin ? currentUser.uid : currentUser.adminId;

      final selectedWorker =
          await firestoreService.getUser(_selectedWorkerName!);

      if (_isEditMode) {
        List<TaskAttachment> attachments = List.from(_existingAttachments);

        if (_selectedFiles.isNotEmpty) {
          final uploadResult = await storageService.uploadTaskAttachments(
            widget.taskId!,
            _selectedFiles,
          );
          if (uploadResult.errorMessage != null && mounted) {
            UiHelpers.showSnackBar(context, uploadResult.errorMessage!,
                isError: true);
          }
          attachments.addAll(uploadResult.attachments);
        }

        final task = TaskModel(
          id: widget.taskId!,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          workerName: _selectedWorkerName!,
          adminName: currentUser.name,
          adminId: _existingTask?.adminId ?? adminId ?? '',
          status:
              _isScheduled ? 'scheduled' : (_existingTask?.status ?? 'pending'),
          priority: _selectedPriority,
          priorityOrder: _priorityOrder,
          deadline: _selectedDeadline,
          attachments: attachments,
          createdAt: _existingTask?.createdAt ?? DateTime.now(),
          updatedAt: DateTime.now(),
          scheduledAt: _isScheduled ? _scheduledAt : null,
          isRecurring: _isRecurring,
          recurringType: _isRecurring ? _recurringType : null,
          recurringEndDate: _isRecurring ? _recurringEndDate : null,
          parentTaskId: _existingTask?.parentTaskId,
          defectId: _selectedDefectId,
          assignerId: _selectedAssignerId,
          assignerName: _selectedAssignerName,
        );

        await firestoreService.updateTask(task.id, task.toFirestore());

        if (_selectedDefectId != null) {
          final defect = await firestoreService.getDefect(_selectedDefectId!);
          if (defect != null) {
            final updatedLinkedTasks = List<String>.from(defect.linkedTaskIds);
            if (!updatedLinkedTasks.contains(task.id)) {
              updatedLinkedTasks.add(task.id);
              await firestoreService.updateDefect(_selectedDefectId!, {
                'linkedTaskIds': updatedLinkedTasks,
              });
            }
          }
        }

        if (mounted) {
          UiHelpers.showSnackBar(context, 'Task updated successfully');
          context.pop();
        }
      } else {
        final task = TaskModel(
          id: '',
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          workerName: _selectedWorkerName!,
          adminName: currentUser.name,
          adminId: adminId ?? '',
          status: _isScheduled ? 'scheduled' : 'pending',
          priority: _selectedPriority,
          priorityOrder: _priorityOrder,
          deadline: _selectedDeadline,
          attachments: [],
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
          scheduledAt: _isScheduled ? _scheduledAt : null,
          isRecurring: _isRecurring,
          recurringType: _isRecurring ? _recurringType : null,
          recurringEndDate: _isRecurring ? _recurringEndDate : null,
          defectId: _selectedDefectId,
          assignerId: _selectedAssignerId,
          assignerName: _selectedAssignerName,
        );

        final taskId = await firestoreService.createTask(task);

        if (_selectedDefectId != null) {
          final defect = await firestoreService.getDefect(_selectedDefectId!);
          if (defect != null) {
            final updatedLinkedTasks = List<String>.from(defect.linkedTaskIds);
            if (!updatedLinkedTasks.contains(taskId)) {
              updatedLinkedTasks.add(taskId);
              await firestoreService.updateDefect(_selectedDefectId!, {
                'linkedTaskIds': updatedLinkedTasks,
              });
            }
          }
        }

        if (_selectedFiles.isNotEmpty) {
          final uploadResult = await storageService.uploadTaskAttachments(
            taskId,
            _selectedFiles,
          );

          if (uploadResult.errorMessage != null && mounted) {
            UiHelpers.showSnackBar(context, uploadResult.errorMessage!,
                isError: true);
          }

          if (uploadResult.attachments.isNotEmpty) {
            final existingAttachments =
                List<TaskAttachment>.from(_existingAttachments);
            existingAttachments.addAll(uploadResult.attachments);
            await firestoreService.updateTask(taskId, {
              'attachments': existingAttachments.map((a) => a.toMap()).toList(),
            });
          }
        }

        if (mounted) {
          UiHelpers.showSnackBar(
              context, 'Task created successfully with attachments');
          context.pop();
        }
      }
    } catch (e) {
      if (mounted) {
        UiHelpers.showSnackBar(context, 'Failed to save task: $e',
            isError: true);
      }
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteTask() async {
    final confirmed = await UiHelpers.showConfirmDialog(
      context,
      title: 'Delete Task',
      message: 'Are you sure you want to delete this task?',
      confirmText: 'Delete',
      confirmColor: Colors.red,
    );

    if (confirmed == true && mounted) {
      setState(() => _isLoading = true);
      try {
        await context.read<FirestoreService>().deleteTask(widget.taskId!);
        if (mounted) {
          UiHelpers.showSnackBar(context, 'Task deleted successfully');
          context.pop();
        }
      } catch (e) {
        if (mounted) {
          UiHelpers.showSnackBar(context, 'Failed to delete task',
              isError: true);
          setState(() => _isLoading = false);
        }
      }
    }
  }
}
