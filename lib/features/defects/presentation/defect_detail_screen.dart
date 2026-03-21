import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:web/web.dart' as web;
import '../../../services/auth_service.dart';
import '../../../services/firestore_service.dart';
import '../domain/defect_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/widgets/common_widgets.dart';

class DefectDetailScreen extends StatefulWidget {
  final String defectId;

  const DefectDetailScreen({super.key, required this.defectId});

  @override
  State<DefectDetailScreen> createState() => _DefectDetailScreenState();
}

class _DefectDetailScreenState extends State<DefectDetailScreen> {
  final _responseController = TextEditingController();
  bool _isUpdating = false;

  @override
  void dispose() {
    _responseController.dispose();
    super.dispose();
  }

  Future<void> _updateStatus(String status) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          status == 'resolved' ? 'Resolve Defect' : 'Reject Defect',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              status == 'resolved'
                  ? 'Are you sure you want to mark this defect as resolved?'
                  : 'Are you sure you want to reject this defect report?',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _responseController,
              decoration: InputDecoration(
                labelText: 'Response (optional)',
                hintText: 'Add a note...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              maxLines: 3,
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
              backgroundColor: status == 'resolved' ? Colors.green : Colors.red,
            ),
            child: Text(status == 'resolved' ? 'Resolve' : 'Reject'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isUpdating = true);

    try {
      await context.read<FirestoreService>().updateDefectStatus(
            widget.defectId,
            status,
            adminResponse: _responseController.text.trim().isNotEmpty
                ? _responseController.text.trim()
                : null,
          );

      if (mounted) {
        UiHelpers.showSnackBar(
          context,
          status == 'resolved' ? 'Defect resolved' : 'Defect rejected',
        );
        _responseController.clear();
      }
    } catch (e) {
      if (mounted) {
        UiHelpers.showSnackBar(context, 'Failed to update: $e', isError: true);
      }
    }

    if (mounted) {
      setState(() => _isUpdating = false);
    }
  }

  void _downloadImage(String url, String fileName) {
    if (kIsWeb) {
      final anchor = web.HTMLAnchorElement()
        ..href = url
        ..download = fileName
        ..target = '_blank';
      web.document.body?.appendChild(anchor);
      anchor.click();
      anchor.remove();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final currentUser = authService.currentUserModel;
    final isAdmin =
        currentUser?.isAdmin == true || currentUser?.isManager == true;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Defect Details'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: StreamBuilder<DefectModel?>(
        stream: firestoreService.defectStream(widget.defectId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingWidget(message: 'Loading...');
          }

          final defect = snapshot.data;
          if (defect == null) {
            return const Center(child: Text('Defect not found'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildStatusBadge(defect),
                const SizedBox(height: 16),
                _buildTaskInfo(defect),
                const SizedBox(height: 16),
                _buildDescription(defect),
                const SizedBox(height: 24),
                _buildImages(defect),
                const SizedBox(height: 24),
                _buildReportedBy(defect),
                if (defect.adminResponse != null) ...[
                  const SizedBox(height: 16),
                  _buildAdminResponse(defect),
                ],
                if (isAdmin && defect.isPending) ...[
                  const SizedBox(height: 24),
                  _buildActionButtons(),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusBadge(DefectModel defect) {
    Color color;
    IconData icon;
    String text;

    switch (defect.status) {
      case 'pending':
        color = Colors.orange;
        icon = Icons.pending;
        text = 'Pending Review';
        break;
      case 'resolved':
        color = Colors.green;
        icon = Icons.check_circle;
        text = 'Resolved';
        break;
      case 'rejected':
        color = Colors.red;
        icon = Icons.cancel;
        text = 'Rejected';
        break;
      default:
        color = Colors.grey;
        icon = Icons.help;
        text = defect.status;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskInfo(DefectModel defect) {
    if (defect.taskTitle == null) return const SizedBox.shrink();

    return Card(
      child: ListTile(
        leading: const Icon(Icons.task_alt, color: AppTheme.primaryColor),
        title: const Text('Related Task'),
        subtitle: Text(
          defect.taskTitle!,
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push('/task/${defect.taskId}'),
      ),
    );
  }

  Widget _buildDescription(DefectModel defect) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Description',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Text(
            defect.description,
            style: const TextStyle(height: 1.5),
          ),
        ),
      ],
    );
  }

  Widget _buildImages(DefectModel defect) {
    if (defect.images.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Attached Images',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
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
                '${defect.images.length}',
                style: const TextStyle(
                  color: AppTheme.primaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 150,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: defect.images.length,
            itemBuilder: (context, index) {
              final image = defect.images[index];
              return GestureDetector(
                onTap: () => _showImagePreview(defect, index),
                child: Container(
                  width: 150,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CachedNetworkImage(
                          imageUrl: image.url,
                          fit: BoxFit.cover,
                          width: 150,
                          height: 150,
                          placeholder: (context, url) => Container(
                            color: Colors.grey.shade200,
                            child: const Center(
                                child: CircularProgressIndicator()),
                          ),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey.shade200,
                            child: const Icon(Icons.error),
                          ),
                        ),
                      ),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: GestureDetector(
                          onTap: () => _downloadImage(image.url, image.name),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.download,
                              color: Colors.white,
                              size: 18,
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
    );
  }

  void _showImagePreview(DefectModel defect, int initialIndex) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Stack(
          children: [
            PageView.builder(
              itemCount: defect.images.length,
              controller: PageController(initialPage: initialIndex),
              itemBuilder: (context, index) {
                final image = defect.images[index];
                return Center(
                  child: InteractiveViewer(
                    child: CachedNetworkImage(
                      imageUrl: image.url,
                      fit: BoxFit.contain,
                      placeholder: (context, url) => const Center(
                        child: CircularProgressIndicator(),
                      ),
                      errorWidget: (context, url, error) => const Icon(
                        Icons.error,
                        size: 64,
                        color: Colors.white,
                      ),
                    ),
                  ),
                );
              },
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

  Widget _buildReportedBy(DefectModel defect) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.2),
              child: Text(
                defect.reportedByName.isNotEmpty
                    ? defect.reportedByName[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Reported By',
                    style: TextStyle(
                      color: Colors.grey,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    defect.reportedByName,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'Reported On',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 12,
                  ),
                ),
                Text(
                  DateHelpers.formatDateTime(defect.createdAt),
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdminResponse(DefectModel defect) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.reply, color: Colors.blue, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Admin Response',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(defect.adminResponse!),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _isUpdating ? null : () => _updateStatus('rejected'),
            icon: const Icon(Icons.close),
            label: const Text('Reject'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _isUpdating ? null : () => _updateStatus('resolved'),
            icon: const Icon(Icons.check),
            label: const Text('Resolve'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }
}
