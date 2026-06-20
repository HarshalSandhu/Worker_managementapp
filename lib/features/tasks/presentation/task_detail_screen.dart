import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:photo_view/photo_view.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../services/auth_service.dart';
import '../../../services/firestore_service.dart';
import '../domain/task_model.dart';
import '../domain/comment_model.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/constants/app_constants.dart';

class TaskDetailScreen extends StatefulWidget {
  final String taskId;

  const TaskDetailScreen({super.key, required this.taskId});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen> {
  final _commentController = TextEditingController();
  bool _isSendingComment = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final firestoreService = context.read<FirestoreService>();

    return StreamBuilder<TaskModel?>(
      stream: firestoreService.taskStream(widget.taskId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: LoadingWidget(message: 'Loading task...'),
          );
        }

        final task = snapshot.data;
        if (task == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Task not found')),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Task Details'),
            actions: [
              if (_canEditTask(task))
                IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => context.push('/edit-task/${task.id}'),
                ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildTaskHeader(task),
                      const SizedBox(height: 24),
                      _buildTaskDescription(task),
                      const SizedBox(height: 24),
                      _buildTaskMetadata(task),
                      if (task.attachments.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        _buildAttachments(task),
                      ],
                      const SizedBox(height: 24),
                      _buildStatusUpdate(task),
                      const SizedBox(height: 24),
                      _buildCommentsSection(),
                    ],
                  ),
                ),
              ),
              _buildCommentInput(),
            ],
          ),
        );
      },
    );
  }

  bool _canEditTask(TaskModel task) {
    final user = context.read<AuthService>().currentUserModel;
    if (user == null) return false;
    return user.isAdmin || user.isManager || task.adminName == user.name;
  }

  Widget _buildTaskHeader(TaskModel task) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                task.title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            PriorityChip(priority: task.priority),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StatusChip(status: task.status),
            if (task.isOverdue)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.errorColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.warning_amber,
                        size: 14, color: AppTheme.errorColor),
                    const SizedBox(width: 4),
                    Text(
                      'Overdue',
                      style: TextStyle(
                        color: AppTheme.errorColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildTaskDescription(TaskModel task) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Description',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Text(
            task.description.isEmpty
                ? 'No description provided'
                : task.description,
            style: TextStyle(
              fontSize: 15,
              color: task.description.isEmpty
                  ? Colors.grey.shade500
                  : Colors.black87,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTaskMetadata(TaskModel task) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildMetadataRow(
              Icons.person_outline,
              'Assigned To',
              task.workerName ?? 'Unknown',
            ),
            const Divider(),
            _buildMetadataRow(
              Icons.person_add_outlined,
              'Assigned By',
              task.assignerName ?? task.adminName ?? 'Unknown',
            ),
            if (task.deadline != null) ...[
              const Divider(),
              _buildMetadataRow(
                Icons.schedule,
                'Deadline',
                DateHelpers.formatDateTime(task.deadline!),
                valueColor: task.isOverdue ? AppTheme.errorColor : null,
              ),
            ],
            const Divider(),
            _buildMetadataRow(
              Icons.calendar_today_outlined,
              'Created',
              DateHelpers.formatDateTime(task.createdAt),
            ),
            const Divider(),
            _buildMetadataRow(
              Icons.update,
              'Last Updated',
              DateHelpers.formatRelativeDate(task.updatedAt),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetadataRow(IconData icon, String label, String value,
      {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 3,
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: 14,
                color: valueColor ?? Colors.black87,
              ),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachments(TaskModel task) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Text(
              'Attachments',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${task.attachments.length}',
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: task.attachments.length,
            itemBuilder: (context, index) {
              final attachment = task.attachments[index];
              return _buildAttachmentItem(attachment);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAttachmentItem(TaskAttachment attachment) {
    final isImage = attachment.type == 'image';

    return GestureDetector(
      onTap: () {
        if (isImage) {
          _showImagePreview(attachment);
        } else {
          _showAttachmentOptions(attachment);
        }
      },
      child: Container(
        width: 100,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              isImage
                  ? CachedNetworkImage(
                      imageUrl: attachment.url,
                      fit: BoxFit.cover,
                      width: 100,
                      height: 100,
                      placeholder: (context, url) => Container(
                        color: Colors.grey.shade200,
                        child: const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        color: Colors.grey.shade200,
                        child: const Icon(Icons.error, size: 32),
                      ),
                    )
                  : Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _getFileIcon(attachment.type),
                          size: 32,
                          color: Colors.grey.shade600,
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(
                            attachment.name,
                            style: const TextStyle(fontSize: 10),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
              Positioned(
                right: 4,
                bottom: 4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(
                    Icons.open_in_new,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAttachmentOptions(TaskAttachment attachment) async {
    final isImage = attachment.type == 'image';

    await showModalBottomSheet(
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
              if (isImage)
                ListTile(
                  leading: const Icon(Icons.fullscreen),
                  title: const Text('View Full Size'),
                  onTap: () {
                    Navigator.pop(context);
                    _showImagePreview(attachment);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.copy),
                title: const Text('Copy Link'),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: attachment.url));
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Link copied to clipboard')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.download),
                title: const Text('Download'),
                subtitle: Text(_formatFileSize(attachment.size)),
                onTap: () {
                  Navigator.pop(context);
                  _downloadFile(attachment);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showImagePreview(TaskAttachment attachment) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
            title: Text(
              attachment.name,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.download, color: Colors.white),
                onPressed: () => _downloadFile(attachment),
              ),
            ],
          ),
          body: PhotoView(
            imageProvider: CachedNetworkImageProvider(attachment.url),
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

  Future<void> _downloadFile(TaskAttachment attachment) async {
    try {
      final uri = Uri.parse(attachment.url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        throw Exception('Could not launch URL');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to download: $e')),
        );
      }
    }
  }

  String _formatFileSize(int? bytes) {
    if (bytes == null) return 'Unknown size';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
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
      default:
        return Icons.insert_drive_file;
    }
  }

  int _getStatusOrder(String status) {
    switch (status) {
      case 'pending':
        return 0;
      case 'completed':
        return 1;
      case 'checked':
        return 2;
      default:
        return 0;
    }
  }

  bool _canWorkerUpdateToStatus(String currentStatus, String newStatus) {
    final currentOrder = _getStatusOrder(currentStatus);
    final newOrder = _getStatusOrder(newStatus);
    return newOrder > currentOrder;
  }

  Widget _buildStatusUpdate(TaskModel task) {
    final user = context.read<AuthService>().currentUserModel;
    final canUpdateStatus = user != null &&
        (task.workerName == user.name || user.isManager || user.isAdmin);

    if (!canUpdateStatus) return const SizedBox.shrink();

    final isWorker = user!.isWorker;
    final isAdminOrManager = user.isAdmin || user.isManager;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Show check button for admin/manager when task is completed
        if (isAdminOrManager && task.status == 'completed') ...[
          _buildCheckActionCard(task),
          const SizedBox(height: 20),
        ],

        // Show mark complete button for worker when task is pending
        if (isWorker && task.status == 'pending') ...[
          _buildMarkCompleteCard(task),
          const SizedBox(height: 20),
        ],
        if (isAdminOrManager && task.hasStatusChangeRequest) ...[
          _buildPendingRequestCard(task),
          const SizedBox(height: 20),
        ],

        // Show pending request status for worker
        if (isWorker && task.hasStatusChangeRequest) ...[
          _buildWorkerPendingRequestCard(task),
          const SizedBox(height: 20),
        ],

        Row(
          children: [
            const Text(
              'Update Status',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (isWorker) ...[
              const SizedBox(width: 8),
              Tooltip(
                message:
                    'You can only move status forward. To revert, request admin.',
                child: Icon(
                  Icons.info_outline,
                  size: 18,
                  color: Colors.grey.shade500,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        if (isWorker && task.status == 'pending') ...[
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _updateTaskStatus(task.id, 'completed'),
              icon: const Icon(Icons.check_circle, size: 20),
              label: const Text('Mark Complete'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.successColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ] else if (isWorker && task.status == 'completed') ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.successColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AppTheme.successColor.withValues(alpha: 0.3)),
            ),
            child: const Column(
              children: [
                Icon(Icons.hourglass_top,
                    color: AppTheme.successColor, size: 32),
                SizedBox(height: 8),
                Text(
                  'Awaiting Admin Check',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppTheme.successColor,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Your completed task is pending review by admin',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ] else if (isAdminOrManager) ...[
          Row(
            children: ['pending', 'completed', 'checked'].map((status) {
              final isSelected = task.status == status;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: status != 'checked' ? 8 : 0,
                  ),
                  child:
                      _buildStatusButton(task, status, isSelected, true, false),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildPendingRequestCard(TaskModel task) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border:
            Border.all(color: Colors.orange.withValues(alpha: 0.5), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.pending_actions,
                    color: Colors.orange, size: 24),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Status Change Request',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildRequestInfoRow(
              'Requested by', task.requestedByName ?? 'Unknown'),
          const SizedBox(height: 8),
          _buildRequestInfoRow(
            'Requested status',
            TaskStatus.displayName(task.requestedStatus ?? ''),
          ),
          if (task.requestReason != null && task.requestReason!.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildRequestInfoRow('Reason', task.requestReason!),
          ],
          if (task.requestedAt != null) ...[
            const SizedBox(height: 8),
            _buildRequestInfoRow(
                'Requested', DateHelpers.formatRelativeDate(task.requestedAt!)),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _handleRejectRequest(task),
                  icon: const Icon(Icons.close, size: 18),
                  label: const Text('Reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.errorColor,
                    side: BorderSide(color: AppTheme.errorColor),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _handleApproveRequest(task),
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Approve'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.successColor,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWorkerPendingRequestCard(TaskModel task) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.hourglass_top, color: Colors.blue, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Request Pending',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Waiting for admin to approve your request to change status to "${TaskStatus.displayName(task.requestedStatus ?? '')}"',
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckActionCard(TaskModel task) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: AppTheme.primaryColor.withValues(alpha: 0.5), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.check_circle,
                    color: AppTheme.primaryColor, size: 24),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Task Completed by Worker',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Worker ${task.workerName} marked this task as complete. Please review and check to complete.',
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _checkTask(task.id),
              icon: const Icon(Icons.check, size: 18),
              label: const Text('Check & Complete'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMarkCompleteCard(TaskModel task) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.successColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: AppTheme.successColor.withValues(alpha: 0.5), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.successColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.task_alt,
                    color: AppTheme.successColor, size: 24),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Ready to Complete',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.successColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Mark this task as complete. Admin will verify and mark as checked.',
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _markTaskComplete(task.id),
              icon: const Icon(Icons.check, size: 18),
              label: const Text('Mark Complete'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.successColor,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _checkTask(String taskId) async {
    try {
      final firestoreService = context.read<FirestoreService>();
      await firestoreService.updateTask(
          taskId, {'status': 'checked', 'updatedAt': DateTime.now()});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task marked as checked')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _markTaskComplete(String taskId) async {
    try {
      final firestoreService = context.read<FirestoreService>();
      await firestoreService.updateTask(
          taskId, {'status': 'completed', 'updatedAt': DateTime.now()});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task marked as complete')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _showRejectDialog(TaskModel task) async {
    final reasonController = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Task'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Please provide a reason for rejecting this task:'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Enter reason...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
            ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (result == true && reasonController.text.isNotEmpty) {
      await _rejectTask(task.id, reasonController.text);
    }
  }

  Future<void> _approveTask(String taskId) async {
    try {
      final authService = context.read<AuthService>();
      final firestoreService = context.read<FirestoreService>();
      final adminName = authService.currentUserModel?.name ?? 'Admin';

      await firestoreService.approveTask(taskId, adminName);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task approved and completed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to approve: $e')),
        );
      }
    }
  }

  Future<void> _rejectTask(String taskId, String reason) async {
    try {
      final authService = context.read<AuthService>();
      final firestoreService = context.read<FirestoreService>();
      final adminName = authService.currentUserModel?.name ?? 'Admin';

      await firestoreService.rejectTask(taskId, adminName, reason);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Task rejected - returned to pending')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to reject: $e')),
        );
      }
    }
  }

  Widget _buildRequestInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _handleApproveRequest(TaskModel task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Approve Request'),
        content: Text(
          'Change status from "${TaskStatus.displayName(task.status)}" to "${TaskStatus.displayName(task.requestedStatus ?? '')}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.successColor),
            child: const Text('Approve'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await context.read<FirestoreService>().updateTask(task.id, {
        'status': task.requestedStatus,
        'requestedStatus': null,
        'requestReason': null,
        'requestedBy': null,
        'requestedByName': null,
        'requestedAt': null,
      });

      if (mounted) {
        UiHelpers.showSnackBar(context, 'Request approved. Status updated.');
      }
    } catch (e) {
      if (mounted) {
        UiHelpers.showSnackBar(context, 'Failed to approve request',
            isError: true);
      }
    }
  }

  Future<void> _handleRejectRequest(TaskModel task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Request'),
        content: const Text(
            'Are you sure you want to reject this status change request?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style:
                ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await context.read<FirestoreService>().updateTask(task.id, {
        'requestedStatus': null,
        'requestReason': null,
        'requestedBy': null,
        'requestedByName': null,
        'requestedAt': null,
      });

      if (mounted) {
        UiHelpers.showSnackBar(context, 'Request rejected.');
      }
    } catch (e) {
      if (mounted) {
        UiHelpers.showSnackBar(context, 'Failed to reject request',
            isError: true);
      }
    }
  }

  Widget _buildRequestStatusChangeButton(TaskModel task) {
    return OutlinedButton.icon(
      onPressed: () => _showRequestStatusChangeDialog(task),
      icon: const Icon(Icons.history, size: 18),
      label: const Text('Request Status Revert'),
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.orange,
        side: const BorderSide(color: Colors.orange),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      ),
    );
  }

  Future<void> _showRequestStatusChangeDialog(TaskModel task) async {
    final availableStatuses = TaskStatus.all.where((status) {
      return _getStatusOrder(status) < _getStatusOrder(task.status);
    }).toList();

    if (availableStatuses.isEmpty) {
      UiHelpers.showSnackBar(context, 'No previous status to revert to');
      return;
    }

    String selectedStatus = availableStatuses.first;
    final reasonController = TextEditingController();

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (builderContext, setDialogState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.history, color: Colors.orange),
                  SizedBox(width: 12),
                  Expanded(child: Text('Request Status Revert')),
                ],
              ),
              content: SingleChildScrollView(
                child: SizedBox(
                  width: 300,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Current status: ${TaskStatus.displayName(task.status)}',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Revert to:',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      ...availableStatuses.map((status) {
                        return RadioListTile<String>(
                          title: Text(TaskStatus.displayName(status)),
                          value: status,
                          groupValue: selectedStatus,
                          activeColor: _getStatusColor(status),
                          onChanged: (value) {
                            if (value != null) {
                              setDialogState(() => selectedStatus = value);
                            }
                          },
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                        );
                      }),
                      const SizedBox(height: 16),
                      const Text(
                        'Reason (optional):',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: reasonController,
                        decoration: InputDecoration(
                          hintText: 'Why do you need to revert?',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('Cancel'),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(dialogContext, {
                      'status': selectedStatus,
                      'reason': reasonController.text.trim(),
                    });
                  },
                  icon: const Icon(Icons.send, size: 18),
                  label: const Text('Submit'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                  ),
                ),
              ],
            );
          },
        );
      },
    );

    reasonController.dispose();

    if (result != null) {
      await _submitStatusChangeRequest(
          task, result['status']!, result['reason'] ?? '');
    }
  }

  Future<void> _submitStatusChangeRequest(
      TaskModel task, String requestedStatus, String reason) async {
    final user = context.read<AuthService>().currentUserModel;
    final firestoreService = context.read<FirestoreService>();

    if (user == null) return;

    try {
      await firestoreService.updateTask(task.id, {
        'requestedStatus': requestedStatus,
        'requestReason': reason.isNotEmpty ? reason : null,
        'requestedBy': user.uid,
        'requestedByName': user.name,
        'requestedAt': DateTime.now(),
      });

      if (mounted) {
        UiHelpers.showSnackBar(
          context,
          'Request submitted. Admin will review it.',
        );
      }
    } catch (e) {
      if (mounted) {
        UiHelpers.showSnackBar(context, 'Failed to submit request: $e',
            isError: true);
      }
    }
  }

  Widget _buildStatusButton(TaskModel task, String status, bool isSelected,
      bool canUpdate, bool isWorker) {
    Color backgroundColor;
    Color textColor;

    switch (status) {
      case 'pending':
        backgroundColor = isSelected
            ? AppTheme.warningColor
            : AppTheme.warningColor.withValues(alpha: 0.1);
        textColor = isSelected ? Colors.white : AppTheme.warningColor;
        break;
      case 'pending':
        backgroundColor =
            isSelected ? Colors.grey.shade700 : Colors.grey.shade200;
        textColor = isSelected ? Colors.white : Colors.grey.shade700;
        break;
      case 'completed':
        backgroundColor = isSelected
            ? AppTheme.successColor
            : AppTheme.successColor.withValues(alpha: 0.1);
        textColor = isSelected ? Colors.white : AppTheme.successColor;
        break;
      case 'checked':
        backgroundColor = isSelected
            ? AppTheme.primaryColor
            : AppTheme.primaryColor.withValues(alpha: 0.1);
        textColor = isSelected ? Colors.white : AppTheme.primaryColor;
        break;
      default:
        backgroundColor = Colors.grey;
        textColor = Colors.white;
    }

    final isDisabled = isSelected || (!canUpdate && isWorker);

    return Opacity(
      opacity: isDisabled && !isSelected ? 0.5 : 1.0,
      child: InkWell(
        onTap: isDisabled ? null : () => _updateTaskStatus(task.id, status),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(8),
            border: isSelected
                ? null
                : Border.all(color: textColor.withValues(alpha: 0.3)),
          ),
          child: Column(
            children: [
              Text(
                TaskStatus.displayName(status),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              if (isDisabled && !isSelected && isWorker) ...[
                const SizedBox(height: 2),
                Icon(
                  Icons.lock,
                  size: 12,
                  color: textColor.withValues(alpha: 0.7),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _updateTaskStatus(String taskId, String status) async {
    final statusDisplayName = TaskStatus.displayName(status);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Update Task Status'),
        content: Text(
          'Are you sure you want to change the status to "$statusDisplayName"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _getStatusColor(status),
            ),
            child: const Text('Update'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await context.read<FirestoreService>().updateTaskStatus(taskId, status);
      if (mounted) {
        UiHelpers.showSnackBar(
            context, 'Status updated to "$statusDisplayName"');
      }
    } catch (e) {
      if (mounted) {
        UiHelpers.showSnackBar(context, 'Failed to update status',
            isError: true);
      }
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'pending':
        return Colors.grey.shade700;
      case 'completed':
        return AppTheme.successColor;
      case 'checked':
        return AppTheme.primaryColor;
      default:
        return Colors.grey;
    }
  }

  Widget _buildCommentsSection() {
    final firestoreService = context.read<FirestoreService>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Comments',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        StreamBuilder<List<CommentModel>>(
          stream: firestoreService.commentsStream(widget.taskId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final comments = snapshot.data ?? [];

            if (comments.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Center(
                  child: Text(
                    'No comments yet',
                    style: TextStyle(color: Colors.grey.shade500),
                  ),
                ),
              );
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: comments
                  .map((comment) => _buildCommentItem(comment))
                  .toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCommentItem(CommentModel comment) {
    final currentUser = context.read<AuthService>().currentUserModel;
    final isOwnComment = currentUser?.uid == comment.userId;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isOwnComment
            ? AppTheme.primaryColor.withValues(alpha: 0.1)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isOwnComment
              ? AppTheme.primaryColor.withValues(alpha: 0.3)
              : Colors.grey.shade300,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
                child: Text(
                  comment.userName.isNotEmpty
                      ? comment.userName[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      comment.userName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      DateHelpers.formatRelativeDate(comment.createdAt),
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            comment.text,
            style: const TextStyle(
              fontSize: 14,
              height: 1.4,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentInput() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _commentController,
              decoration: InputDecoration(
                hintText: 'Write a comment...',
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
              ),
              maxLines: null,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _sendComment(),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: _isSendingComment ? null : _sendComment,
            icon: _isSendingComment
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send),
            style: IconButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final user = context.read<AuthService>().currentUserModel;
    if (user == null) return;

    setState(() => _isSendingComment = true);

    try {
      final comment = CommentModel(
        id: '',
        taskId: widget.taskId,
        userId: user.uid,
        userName: user.name,
        userProfileUrl: user.profileImageUrl,
        text: text,
        createdAt: DateTime.now(),
      );

      await context.read<FirestoreService>().addComment(comment);
      _commentController.clear();
      if (mounted) {
        UiHelpers.showSnackBar(context, 'Comment added');
      }
    } catch (e) {
      if (mounted) {
        UiHelpers.showSnackBar(context, 'Failed to send comment',
            isError: true);
      }
    }

    if (mounted) {
      setState(() => _isSendingComment = false);
    }
  }
}
