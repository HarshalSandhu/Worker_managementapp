import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../services/auth_service.dart';
import '../../../services/firestore_service.dart';
import '../domain/defect_model.dart';

class AdminDefectsScreen extends StatelessWidget {
  const AdminDefectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final firestoreService = context.read<FirestoreService>();
    final currentUser = authService.currentUserModel;
    final adminId =
        currentUser?.isAdmin == true ? currentUser?.uid : currentUser?.adminId;

    if (adminId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Defects')),
        body: const Center(child: Text('Unauthorized')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Defect Reports'),
        backgroundColor: Colors.orange,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<DefectModel>>(
        stream: firestoreService.defectsForAdminStream(adminId),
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
                  Icon(Icons.check_circle_outline,
                      size: 64, color: Colors.green),
                  SizedBox(height: 16),
                  Text('No defect reports', style: TextStyle(fontSize: 18)),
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
                      Text('By: ${defect.reportedByName}'),
                      Text(
                        _formatDate(defect.createdAt),
                        style: const TextStyle(fontSize: 12),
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
