import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import 'package:csv/csv.dart';
import 'package:go_router/go_router.dart';
import '../../../services/auth_service.dart';
import '../../../services/firestore_service.dart';

class ImportUsersScreen extends StatefulWidget {
  const ImportUsersScreen({super.key});

  @override
  State<ImportUsersScreen> createState() => _ImportUsersScreenState();
}

class _ImportUsersScreenState extends State<ImportUsersScreen> {
  List<Map<String, dynamic>> _parsedUsers = [];
  bool _isLoading = false;
  bool _isImporting = false;
  String? _errorMessage;
  Map<String, dynamic>? _importResult;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Import Users from CSV'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _importResult != null
              ? _buildResultView()
              : _parsedUsers.isEmpty
                  ? _buildUploadView()
                  : _buildPreviewView(),
    );
  }

  Widget _buildUploadView() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.upload_file,
                      size: 48,
                      color: Colors.blue.shade700,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Import Users from CSV',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Select a CSV file with columns: name, phone, email (optional), role (optional)',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _selectFile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.file_open),
                    label: const Text(
                      'Select CSV File',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error, color: Colors.red),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info, color: Colors.blue.shade700),
                    const SizedBox(width: 8),
                    Text(
                      'CSV Format',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'The CSV file should have these columns:',
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'name,phone,email,role\nJohn,9876543210,john@email.com,worker\nJane,9876543211,jane@email.com,worker',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '• name (required)\n• phone (required) - 10 digits\n• email (optional)\n• role (optional) - default: worker',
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

  Widget _buildPreviewView() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.blue.shade50,
          child: Row(
            children: [
              const Icon(Icons.preview, color: Colors.blue),
              const SizedBox(width: 8),
              Text(
                'Preview (${_parsedUsers.length} users found)',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SingleChildScrollView(
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Name')),
                  DataColumn(label: Text('Phone')),
                  DataColumn(label: Text('Email')),
                  DataColumn(label: Text('Role')),
                  DataColumn(label: Text('Status')),
                ],
                rows: _parsedUsers.map((user) {
                  final isValid = user['name'] != null &&
                      user['phone'] != null &&
                      user['name'].toString().isNotEmpty &&
                      user['phone'].toString().isNotEmpty;
                  return DataRow(
                    cells: [
                      DataCell(Text(user['name']?.toString() ?? '')),
                      DataCell(Text(user['phone']?.toString() ?? '')),
                      DataCell(Text(user['email']?.toString() ?? '-')),
                      DataCell(Text(user['role']?.toString() ?? 'worker')),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isValid
                                ? Colors.green.shade100
                                : Colors.red.shade100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isValid ? 'Valid' : 'Invalid',
                            style: TextStyle(
                              color: isValid
                                  ? Colors.green.shade700
                                  : Colors.red.shade700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _parsedUsers = [];
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _isImporting ? null : _importUsers,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: _isImporting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Import Users',
                          style: TextStyle(fontSize: 16),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResultView() {
    final result = _importResult!;
    final createdUsers = result['users'] as List<Map<String, String>>;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_circle,
                      size: 48,
                      color: Colors.green.shade700,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Import Complete!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildStatCard(
                        'Created',
                        result['created'].toString(),
                        Colors.green,
                      ),
                      const SizedBox(width: 16),
                      _buildStatCard(
                        'Skipped',
                        result['skipped'].toString(),
                        Colors.orange,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (createdUsers.isNotEmpty) ...[
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'User Credentials (Share with users)',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: ListView.builder(
                  itemCount: createdUsers.length,
                  itemBuilder: (context, index) {
                    final user = createdUsers[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.orange.shade100,
                        child: Text('${index + 1}'),
                      ),
                      title: Text(user['name'] ?? ''),
                      subtitle: Text('Phone: ${user['phone']}'),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'PWD: ${user['password']}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => context.pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Done'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: color[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: color[700],
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: color[600],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;

        if (file.bytes != null) {
          final content = utf8.decode(file.bytes!);
          _parseCSV(content);
        } else if (file.path != null) {
          final file2 = await FilePicker.platform.pickFiles();
          if (file2 != null &&
              file2.files.isNotEmpty &&
              file2.files.first.bytes != null) {
            final content = utf8.decode(file2.files.first.bytes!);
            _parseCSV(content);
          }
        }
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error selecting file: $e';
      });
    }
  }

  void _parseCSV(String content) {
    try {
      final rows = const CsvToListConverter().convert(content);

      if (rows.isEmpty) {
        setState(() {
          _errorMessage = 'CSV file is empty';
        });
        return;
      }

      final headers =
          rows.first.map((e) => e.toString().toLowerCase().trim()).toList();

      final nameIndex = headers.indexOf('name');
      final phoneIndex = headers.indexOf('phone');
      final emailIndex = headers.indexOf('email');
      final roleIndex = headers.indexOf('role');

      if (nameIndex == -1 || phoneIndex == -1) {
        setState(() {
          _errorMessage = 'CSV must have "name" and "phone" columns';
        });
        return;
      }

      final users = <Map<String, dynamic>>[];
      for (var i = 1; i < rows.length; i++) {
        final row = rows[i];
        if (row.length > nameIndex && row.length > phoneIndex) {
          users.add({
            'name': row[nameIndex].toString().trim(),
            'phone': row[phoneIndex].toString().trim(),
            'email': emailIndex != -1 && row.length > emailIndex
                ? row[emailIndex].toString().trim()
                : null,
            'role': roleIndex != -1 && row.length > roleIndex
                ? row[roleIndex].toString().trim()
                : 'worker',
          });
        }
      }

      setState(() {
        _parsedUsers = users;
        _errorMessage = null;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error parsing CSV: $e';
      });
    }
  }

  Future<void> _importUsers() async {
    final authService = context.read<AuthService>();
    final currentUser = authService.currentUserModel;

    if (currentUser == null) {
      setState(() {
        _errorMessage = 'User not found';
      });
      return;
    }

    setState(() {
      _isImporting = true;
      _errorMessage = null;
    });

    try {
      final firestoreService = context.read<FirestoreService>();
      final result = await firestoreService.importUsersFromCSV(
        users: _parsedUsers,
        adminId: currentUser.uid,
      );

      setState(() {
        _importResult = result;
        _isImporting = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error importing users: $e';
        _isImporting = false;
      });
    }
  }
}
