import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../services/auth_service.dart';
import '../../../services/firestore_service.dart';
import '../domain/defect_model.dart';

class WorkerDefectsScreen extends StatelessWidget {
  const WorkerDefectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final currentUser = authService.currentUserModel;
    final workerId = currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Defect Reports'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<DefectModel>>(
        stream: firestoreService.defectsByWorkerStream(workerId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final defects = snapshot.data ?? [];

          if (defects.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.report_off, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No defect reports', style: TextStyle(fontSize: 18)),
                  SizedBox(height: 8),
                  Text(
                    'Tap + to report a defect',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: defects.length,
            itemBuilder: (context, index) {
              final defect = defects[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: defect.isPending
                        ? Colors.orange
                        : defect.isResolved
                            ? Colors.green
                            : Colors.red,
                    child: Icon(
                      defect.isPending
                          ? Icons.warning
                          : defect.isResolved
                              ? Icons.check
                              : Icons.close,
                      color: Colors.white,
                    ),
                  ),
                  title: Text(
                    defect.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (defect.taskTitle != null)
                        Text('Task: ${defect.taskTitle}'),
                      Text(
                        _formatDate(defect.createdAt),
                        style: const TextStyle(fontSize: 12),
                      ),
                      if (defect.adminResponse != null)
                        Text(
                          'Admin: ${defect.adminResponse}',
                          style: const TextStyle(
                            fontStyle: FontStyle.italic,
                            fontSize: 12,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/defect/${defect.id}'),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
