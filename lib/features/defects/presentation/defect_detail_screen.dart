import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../services/auth_service.dart';
import '../../../services/firestore_service.dart';
import '../domain/defect_model.dart';
import '../../tasks/domain/task_model.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/theme/app_theme.dart';

class DefectDetailScreen extends StatefulWidget {
  final String defectId;

  const DefectDetailScreen({super.key, required this.defectId});

  @override
  State<DefectDetailScreen> createState() => _DefectDetailScreenState();
}

class _DefectDetailScreenState extends State<DefectDetailScreen> {
  final _responseController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _responseController.dispose();
    super.dispose();
  }

  Future<void> _downloadImage(String url, String fileName) async {
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      }
    } catch (e) {
      debugPrint('Failed to download: $e');
    }
  }

  Future<void> _updateStatus(String status) async {
    if (status == 'resolved') {
      final firestoreService = context.read<FirestoreService>();
      final defect = await firestoreService.getDefect(widget.defectId);

      if (defect != null && defect.linkedTaskIds.isNotEmpty) {
        bool allTasksCompleted = true;
        for (final taskId in defect.linkedTaskIds) {
          final task = await firestoreService.getTask(taskId);
          if (task == null || task.status != 'completed') {
            allTasksCompleted = false;
            break;
          }
        }

        if (!allTasksCompleted) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                    'Cannot resolve: linked tasks must be completed first'),
                backgroundColor: Colors.orange,
              ),
            );
            setState(() => _isSubmitting = false);
          }
          return;
        }
      }
    }

    setState(() => _isSubmitting = true);

    try {
      final firestoreService = context.read<FirestoreService>();
      await firestoreService.updateDefectStatus(
        widget.defectId,
        status,
        adminResponse: _responseController.text.trim().isNotEmpty
            ? _responseController.text.trim()
            : null,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ticket marked as $status')),
        );
        _responseController.clear();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final currentUser = authService.currentUserModel;
    final isAdmin =
        currentUser?.isAdmin == true || currentUser?.isManager == true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ticket Details'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DefectModel?>(
        stream: firestoreService.defectStream(widget.defectId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final defect = snapshot.data;
          if (defect == null) {
            return const Center(child: Text('Ticket not found'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: defect.isPending
                                    ? Colors.orange
                                    : defect.isResolved
                                        ? Colors.green
                                        : Colors.red,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                defect.status.toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Description',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(defect.description),
                        if (defect.taskTitle != null) ...[
                          const SizedBox(height: 16),
                          const Text(
                            'Related Task',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(defect.taskTitle!),
                        ],
                        const SizedBox(height: 16),
                        Text(
                          'Reported by: ${defect.reportedByName}',
                          style: const TextStyle(color: Colors.grey),
                        ),
                        Text(
                          'Date: ${_formatDate(defect.createdAt)}',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (defect.images.isNotEmpty) ...[
                  const Text(
                    'Images',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 120,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: defect.images.length,
                      itemBuilder: (context, index) {
                        final image = defect.images[index];
                        return GestureDetector(
                          onTap: () => _showImageDialog(image),
                          child: Container(
                            width: 120,
                            height: 120,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              color: Colors.grey[200],
                            ),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: CachedNetworkImage(
                                    imageUrl: image.url,
                                    fit: BoxFit.cover,
                                    width: 120,
                                    height: 120,
                                    placeholder: (context, url) => const Center(
                                        child: CircularProgressIndicator()),
                                    errorWidget: (context, url, error) =>
                                        const Icon(Icons.broken_image),
                                  ),
                                ),
                                Positioned(
                                  right: 4,
                                  bottom: 4,
                                  child: GestureDetector(
                                    onTap: () =>
                                        _downloadImage(image.url, image.name),
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Icon(
                                        Icons.download,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
                if (defect.adminResponse != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: Colors.grey[100],
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Admin Response',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(defect.adminResponse!),
                        ],
                      ),
                    ),
                  ),
                ],
                if (defect.linkedTaskIds.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Linked Tasks',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...defect.linkedTaskIds
                      .map((taskId) => _buildLinkedTaskItem(taskId)),
                  const SizedBox(height: 12),
                  if (isAdmin)
                    OutlinedButton.icon(
                      onPressed: () => context
                          .push('/create-task?defectId=${widget.defectId}'),
                      icon: const Icon(Icons.add),
                      label: const Text('Create Task for this Ticket'),
                    ),
                ] else if (isAdmin && defect.isPending) ...[
                  const SizedBox(height: 24),
                  OutlinedButton.icon(
                    onPressed: () => context
                        .push('/create-task?defectId=${widget.defectId}'),
                    icon: const Icon(Icons.add),
                    label: const Text('Create Task for this Ticket'),
                  ),
                ],
                if (isAdmin &&
                    (defect.isPending || defect.status == 'in_progress')) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Admin Actions',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _responseController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Add a response (optional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isSubmitting
                              ? null
                              : () => _updateStatus('resolved'),
                          icon: const Icon(Icons.check),
                          label: const Text('Resolve'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isSubmitting
                              ? null
                              : () => _updateStatus('rejected'),
                          icon: const Icon(Icons.close),
                          label: const Text('Reject'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  void _showImageDialog(DefectImage image) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text(image.name),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            CachedNetworkImage(
              imageUrl: image.url,
              fit: BoxFit.contain,
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton.icon(
                onPressed: () {
                  _downloadImage(image.url, image.name);
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.download),
                label: const Text('Download'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLinkedTaskItem(String taskId) {
    final firestoreService = context.read<FirestoreService>();

    return FutureBuilder<TaskModel?>(
      future: firestoreService.getTask(taskId),
      builder: (context, snapshot) {
        final task = snapshot.data;
        if (task == null) {
          return ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.task, color: Colors.grey),
            title: const Text('Task not found'),
            subtitle: Text('ID: $taskId'),
          );
        }

        Color statusColor;
        switch (task.status) {
          case 'pending':
            statusColor = Colors.orange;
            break;
          case 'in_progress':
            statusColor = Colors.blue;
            break;
          case 'completed':
            statusColor = Colors.green;
            break;
          default:
            statusColor = Colors.grey;
        }

        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.task, color: statusColor, size: 20),
          ),
          title: Text(
            task.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text('Assigned to: ${task.workerName}'),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              task.status.replaceAll('_', ' '),
              style: TextStyle(
                color: statusColor,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          onTap: () => context.push('/task/${task.id}'),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
