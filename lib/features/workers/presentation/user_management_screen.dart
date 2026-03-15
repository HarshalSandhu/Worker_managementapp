import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../services/auth_service.dart';
import '../../../services/firestore_service.dart';
import '../../../features/auth/domain/user_model.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/helpers.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  String _filterRole = 'all';
  String _filterStatus = 'all';

  @override
  Widget build(BuildContext context) {
    final firestoreService = context.read<FirestoreService>();
    final authService = context.read<AuthService>();
    final adminId = authService.currentUserModel?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add),
            onPressed: _showCreateUserDialog,
            tooltip: 'Add User',
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilters(),
          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: firestoreService.usersStream(
                role: _filterRole == 'all' ? null : _filterRole,
                adminId: adminId,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingWidget(message: 'Loading users...');
                }

                var users = snapshot.data ?? [];

                if (_filterStatus != 'all') {
                  users = users.where((u) => u.status == _filterStatus).toList();
                }

                if (users.isEmpty) {
                  return const EmptyStateWidget(
                    icon: Icons.people,
                    title: 'No users found',
                    subtitle: 'Add users to get started',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    return _buildUserCard(users[index]);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateUserDialog,
        icon: const Icon(Icons.person_add),
        label: const Text('Add User'),
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Row(
        children: [
          const Text('Filter by: ', style: TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(width: 16),
          DropdownButton<String>(
            value: _filterRole,
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All Roles')),
              DropdownMenuItem(value: 'admin', child: Text('Admins')),
              DropdownMenuItem(value: 'manager', child: Text('Managers')),
              DropdownMenuItem(value: 'worker', child: Text('Workers')),
            ],
            onChanged: (value) => setState(() => _filterRole = value!),
          ),
          const SizedBox(width: 24),
          DropdownButton<String>(
            value: _filterStatus,
            underline: const SizedBox.shrink(),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All Status')),
              DropdownMenuItem(value: 'active', child: Text('Active')),
              DropdownMenuItem(value: 'inactive', child: Text('Inactive')),
            ],
            onChanged: (value) => setState(() => _filterStatus = value!),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(UserModel user) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: _getRoleColor(user.role).withValues(alpha: 0.2),
              child: Text(
                user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                style: TextStyle(
                  color: _getRoleColor(user.role),
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        user.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      _buildRoleBadge(user.role),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.email ?? user.phone ?? 'No contact',
                    style: TextStyle(color: Colors.grey.shade600),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Joined: ${DateHelpers.formatDate(user.createdAt)}',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _buildStatusBadge(user.status),
                const SizedBox(height: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (user.isWorker)
                      IconButton(
                        icon: const Icon(Icons.lock_reset, color: AppTheme.primaryColor),
                        tooltip: 'Reset PIN',
                        onPressed: () => _showResetPinDialog(user),
                      ),
                    IconButton(
                      icon: Icon(
                        user.isActive ? Icons.block : Icons.check_circle,
                        color: user.isActive ? Colors.orange : AppTheme.successColor,
                      ),
                      tooltip: user.isActive ? 'Deactivate' : 'Activate',
                      onPressed: () => _toggleUserStatus(user),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      tooltip: 'Delete',
                      onPressed: () => _deleteUser(user),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'admin':
        return Colors.red;
      case 'manager':
        return Colors.purple;
      default:
        return AppTheme.primaryColor;
    }
  }

  Widget _buildRoleBadge(String role) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: _getRoleColor(role).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        role.toUpperCase(),
        style: TextStyle(
          color: _getRoleColor(role),
          fontWeight: FontWeight.w600,
          fontSize: 10,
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
            ? AppTheme.successColor.withValues(alpha: 0.2)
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

  Future<void> _toggleUserStatus(UserModel user) async {
    final newStatus = user.isActive ? 'inactive' : 'active';
    final actionText = newStatus == 'active' ? 'activate' : 'deactivate';
    
    final confirmed = await UiHelpers.showConfirmDialog(
      context,
      title: '${actionText.substring(0, 1).toUpperCase()}${actionText.substring(1)} User',
      message: 'Are you sure you want to $actionText "${user.name}"?',
      confirmText: actionText.substring(0, 1).toUpperCase() + actionText.substring(1),
      confirmColor: newStatus == 'active' ? AppTheme.successColor : Colors.orange,
    );
    
    if (confirmed != true) return;
    
    try {
      await context.read<FirestoreService>().updateUser(user.uid, {'status': newStatus});
      if (mounted) {
        UiHelpers.showSnackBar(
          context,
          'User ${newStatus == 'active' ? 'activated' : 'deactivated'}',
        );
      }
    } catch (e) {
      if (mounted) {
        UiHelpers.showSnackBar(context, 'Failed to update user', isError: true);
      }
    }
  }

  Future<void> _deleteUser(UserModel user) async {
    final confirmed = await UiHelpers.showConfirmDialog(
      context,
      title: 'Delete User',
      message: 'Are you sure you want to delete "${user.name}"? This action cannot be undone.',
      confirmText: 'Delete',
      confirmColor: Colors.red,
    );

    if (confirmed == true && mounted) {
      try {
        await context.read<FirestoreService>().deleteUser(user.uid);
        if (mounted) {
          UiHelpers.showSnackBar(context, 'User deleted successfully');
        }
      } catch (e) {
        if (mounted) {
          UiHelpers.showSnackBar(context, 'Failed to delete user', isError: true);
        }
      }
    }
  }

  void _showCreateUserDialog() {
    showDialog(
      context: context,
      builder: (context) => const _CreateUserDialog(),
    );
  }

  Future<void> _showResetPinDialog(UserModel user) async {
    final pinController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool isLoading = false;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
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
                  onPressed: isLoading ? null : () => Navigator.pop(dialogContext, false),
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
                            final pinHash = sha256.convert(utf8.encode(newPin)).toString();

                            await context.read<FirestoreService>().updateUser(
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
                                SnackBar(content: Text('Failed to reset PIN: $e')),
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

    if (result == true && mounted) {
      UiHelpers.showSnackBar(context, 'PIN reset successfully for ${user.name}');
    }
  }
}

class _CreateUserDialog extends StatefulWidget {
  const _CreateUserDialog();

  @override
  State<_CreateUserDialog> createState() => _CreateUserDialogState();
}

class _CreateUserDialogState extends State<_CreateUserDialog> {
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
    final screenWidth = MediaQuery.of(context).size.width;

    return AlertDialog(
      title: const Text('Create New User'),
      content: SizedBox(
        width: screenWidth > 500 ? 450 : screenWidth * 0.9,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: _selectedRole,
                  decoration: const InputDecoration(
                    labelText: 'Role',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'worker', child: Text('Worker (Phone + PIN Login)')),
                    DropdownMenuItem(value: 'manager', child: Text('Manager (Email Login)')),
                  ],
                  onChanged: (value) => setState(() => _selectedRole = value!),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (v) =>
                      v?.trim().isEmpty == true ? 'Name is required' : null,
                ),
                const SizedBox(height: 16),
                if (_isWorkerRole) ...[
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number (with country code)',
                      prefixIcon: Icon(Icons.phone_outlined),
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
                      prefixIcon: Icon(Icons.lock_outline),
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
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: ValidationHelpers.validateEmail,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      prefixIcon: Icon(Icons.lock_outlined),
                    ),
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
              : const Text('Create User'),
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
