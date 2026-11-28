import 'package:flutter/material.dart';

import '../../models/user.dart';
import '../../services/app_scope.dart';
import '../../theme/app_theme.dart';
import '../../widgets/cards/user_card.dart';
import '../../widgets/common/app_snackbar.dart';
import '../../widgets/common/confirm_dialog.dart';
import '../../widgets/common/empty_state.dart';
import 'admin_user_detail_screen.dart';

/// Admin screen: list of every registered user with a search box and
/// an activate / deactivate switch (local state only).
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _toggleActive(User user) async {
    final activate = !user.isActive;
    final confirmed = await ConfirmDialog.show(
      context,
      title: activate ? 'Activate account' : 'Deactivate account',
      message: activate
          ? 'Activate the account of ${user.fullName}?'
          : 'Deactivate the account of ${user.fullName}? '
                'The user will not be able to login.',
      confirmLabel: activate ? 'Activate' : 'Deactivate',
      destructive: !activate,
    );
    if (!confirmed || !mounted) return;

    AppScope.read(context).setUserActive(user.id, activate);
    AppSnack.success(
      context,
      activate
          ? '${user.fullName} can login again.'
          : '${user.fullName} has been deactivated.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = AppScope.watch(context);
    final query = _query.toLowerCase();
    final users = data.normalUsers
        .where(
          (user) =>
              query.isEmpty ||
              user.fullName.toLowerCase().contains(query) ||
              user.email.toLowerCase().contains(query) ||
              user.area.toLowerCase().contains(query) ||
              user.phone.contains(query),
        )
        .toList();
    final activeCount = data.normalUsers.where((user) => user.isActive).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Users')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                        decoration: InputDecoration(
                          hintText: 'Search by name, email, area or phone',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _query.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.close),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _query = '');
                                  },
                                ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${users.length} users shown - $activeCount active',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textGrey,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: users.isEmpty
                  ? const EmptyState(
                      icon: Icons.person_search_outlined,
                      title: 'No users found',
                      message: 'Try a different search term.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        final user = users[index];
                        return Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 720),
                            child: UserCard(
                              user: user,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      AdminUserDetailScreen(userId: user.id),
                                ),
                              ),
                              onToggleActive: () => _toggleActive(user),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
