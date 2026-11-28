import 'package:flutter/material.dart';

import 'database/database_helper.dart';
import 'database/database_service.dart';
import 'database/session_service.dart';
import 'login_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class AdminUserManagementScreen extends StatefulWidget {
  const AdminUserManagementScreen({super.key});

  @override
  State<AdminUserManagementScreen> createState() =>
      _AdminUserManagementScreenState();
}

class _AdminUserManagementScreenState
    extends State<AdminUserManagementScreen> {
  final DatabaseService _databaseService = DatabaseService();
  final DatabaseHelper _databaseHelper = DatabaseHelper.instance;

  bool _loading = true;

  List<Map<String, dynamic>> _users = [];

  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _checkAdminAccess();
  }

  Future<void> _checkAdminAccess() async {
    if (!SessionService.isLoggedIn ||
        !SessionService.isAdmin) {
      if (!mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );

      return;
    }

    await _loadUsers();
  }

  Future<void> _loadUsers() async {
    if (!SessionService.isAdmin) {
      _redirectUnauthorized();
      return;
    }

    if (mounted) {
      setState(() {
        _loading = true;
      });
    }

    try {
      final users =
          await _databaseService.getAllUsers();

      if (!mounted) return;

      setState(() {
        _users = users;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _users = [];
        _loading = false;
      });

      _showMessage(
        'Unable to load users: $e',
        error: true,
      );
    }
  }

  void _redirectUnauthorized() {
    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginScreen(),
      ),
      (route) => false,
    );
  }

  List<Map<String, dynamic>> get _filteredUsers {
    if (_searchQuery.trim().isEmpty) {
      return _users;
    }

    final query =
        _searchQuery.trim().toLowerCase();

    return _users.where((user) {
      final name =
          user['full_name']?.toString().toLowerCase() ??
              '';

      final email =
          user['email']?.toString().toLowerCase() ??
              '';

      final role =
          user['role']?.toString().toLowerCase() ??
              '';

      final status =
          user['account_status']
                  ?.toString()
                  .toLowerCase() ??
              '';

      return name.contains(query) ||
          email.contains(query) ||
          role.contains(query) ||
          status.contains(query);
    }).toList();
  }

  Future<void> _changeUserStatus(
    Map<String, dynamic> user,
    String newStatus,
  ) async {
    if (!SessionService.isAdmin) {
      _redirectUnauthorized();
      return;
    }

    final userId =
        int.tryParse(
              user['user_id']?.toString() ?? '',
            ) ??
            0;

    if (userId == 0) return;

    final role =
        user['role']?.toString().toLowerCase() ??
            'student';

    if (role == 'admin') {
      _showMessage(
        'Administrator accounts cannot be changed here.',
        error: true,
      );
      return;
    }

    try {
      final database =
          await _databaseHelper.database;

      await database.update(
        'users',
        {
          'account_status': newStatus,
          'updated_at':
              DateTime.now().toIso8601String(),
        },
        where: 'user_id = ?',
        whereArgs: [userId],
      );

      await _loadUsers();

      if (!mounted) return;

      _showMessage(
        newStatus == 'active'
            ? 'User account activated.'
            : 'User account deactivated.',
      );
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        'Unable to update account: $e',
        error: true,
      );
    }
  }

  void _confirmStatusChange(
    Map<String, dynamic> user,
    bool currentlyActive,
  ) {
    final name =
        user['full_name']?.toString() ??
            'this user';

    final newStatus =
        currentlyActive ? 'inactive' : 'active';

    final action =
        currentlyActive ? 'deactivate' : 'activate';

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: SkillXColors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(
              color: SkillXColors.border,
            ),
          ),
          title: Text(
            '${action[0].toUpperCase()}${action.substring(1)} user?',
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: SkillXColors.ink,
            ),
          ),
          content: Text(
            'Are you sure you want to $action "$name"?',
            style: const TextStyle(
              color: SkillXColors.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: SkillXColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);

                _changeUserStatus(
                  user,
                  newStatus,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    currentlyActive
                        ? SkillXColors.red
                        : SkillXColors.green,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(14),
                ),
              ),
              child: Text(
                action[0].toUpperCase() +
                    action.substring(1),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showMessage(
    String message, {
    bool error = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor:
              error
                  ? SkillXColors.red
                  : SkillXColors.green,
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(14),
          ),
        ),
      );
  }

  void _showUserDetails(
    Map<String, dynamic> user,
  ) {
    final name =
        user['full_name']?.toString() ??
            'Unknown User';

    final email =
        user['email']?.toString() ??
            '';

    final role =
        user['role']?.toString() ??
            'student';

    final status =
        user['account_status']?.toString() ??
            'active';

    final createdAt =
        user['created_at']?.toString() ??
            'Not available';

    final updatedAt =
        user['updated_at']?.toString() ??
            'Not available';

    final userId =
        user['user_id']?.toString() ??
            'N/A';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) {
        return Container(
          decoration: const BoxDecoration(
            color: SkillXColors.surface,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(28),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(
            20,
            12,
            20,
            28,
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: SkillXColors.border,
                    borderRadius:
                        BorderRadius.circular(10),
                  ),
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    SkillXAvatar(
                      name: name,
                      radius: 29,
                      gradient:
                          SkillXColors.gradientBluePurple,
                    ),

                    const SizedBox(width: 14),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow:
                                TextOverflow.ellipsis,
                            style:
                                SkillXTypography.titleMedium.copyWith(
                              fontSize: 19,
                              fontWeight:
                                  FontWeight.w800,
                              color:
                                  SkillXColors.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            email,
                            maxLines: 1,
                            overflow:
                                TextOverflow.ellipsis,
                            style:
                                const TextStyle(
                              fontSize: 12,
                              color: SkillXColors
                                  .textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                _buildDetailRow(
                  'User ID',
                  userId,
                  Icons.badge_outlined,
                ),

                _buildDetailRow(
                  'Role',
                  role,
                  Icons.admin_panel_settings_outlined,
                ),

                _buildDetailRow(
                  'Account Status',
                  status,
                  Icons.verified_user_outlined,
                ),

                _buildDetailRow(
                  'Created',
                  createdAt,
                  Icons.calendar_today_outlined,
                ),

                _buildDetailRow(
                  'Last Updated',
                  updatedAt,
                  Icons.update_outlined,
                ),

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  child: SkillXButton(
                    onPressed: () {
                      Navigator.pop(sheetContext);
                    },
                    type: SkillXButtonType.outline,
                    child: const Text(
                      'Close',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!SessionService.isLoggedIn ||
        !SessionService.isAdmin) {
      return const Scaffold(
        backgroundColor: SkillXColors.background,
        body: Center(
          child: CircularProgressIndicator(
            color: SkillXColors.blue,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: AppBar(
        backgroundColor: SkillXColors.background,
        foregroundColor: SkillXColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 4,
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(
                  SkillXColors.gradientBluePurple,
                ),
                borderRadius:
                    BorderRadius.circular(13),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.people_alt_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  'Administration',
                  style: SkillXTypography.labelMedium.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: SkillXColors.textSecondary,
                  ),
                ),
                Text(
                  'User Management',
                  style: SkillXTypography.titleMedium.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: SkillXColors.ink,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _loadUsers,
            tooltip: 'Refresh users',
            icon: const Icon(
              Icons.refresh_rounded,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                color: SkillXColors.blue,
              ),
            )
          : RefreshIndicator(
              color: SkillXColors.blue,
              backgroundColor: SkillXColors.surface,
              onRefresh: _loadUsers,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  16,
                  6,
                  16,
                  30,
                ),
                children: [
                  _buildOverviewCard(),

                  const SizedBox(height: 16),

                  _buildSearchBox(),

                  const SizedBox(height: 14),

                  _buildResultsHeader(),

                  const SizedBox(height: 9),

                  if (_filteredUsers.isEmpty)
                    _buildEmptyState()
                  else
                    ..._filteredUsers.map(
                      _buildUserCard,
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildOverviewCard() {
    final total = _users.length;

    final students = _users.where((user) {
      return (user['role']
                  ?.toString()
                  .toLowerCase() ??
              'student') ==
          'student';
    }).length;

    final active = _users.where((user) {
      return (user['account_status']
                  ?.toString()
                  .toLowerCase() ??
              'active') ==
          'active';
    }).length;

    final inactive = _users.where((user) {
      return (user['account_status']
                  ?.toString()
                  .toLowerCase() ??
              'active') !=
          'active';
    }).length;

    return SkillXCard(
      padding: const EdgeInsets.all(17),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: SkillXColors.linear(
                    SkillXColors.gradientBluePurple,
                  ),
                  borderRadius:
                      BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.people_alt_outlined,
                  color: Colors.white,
                ),
              ),

              const SizedBox(width: 12),

              const Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Registered Users',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: SkillXColors.ink,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Manage SkillX accounts',
                      style: TextStyle(
                        fontSize: 11,
                        color: SkillXColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  gradient: SkillXColors.linear(
                    SkillXColors.gradientPurplePink,
                  ),
                  borderRadius:
                      BorderRadius.circular(12),
                ),
                child: Text(
                  total.toString(),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 17),

          Row(
            children: [
              Expanded(
                child: _buildMiniStat(
                  'Students',
                  students,
                  SkillXColors.cyan,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMiniStat(
                  'Active',
                  active,
                  SkillXColors.green,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildMiniStat(
                  'Inactive',
                  inactive,
                  SkillXColors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(
    String label,
    int value,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 11,
        horizontal: 8,
      ),
      decoration: BoxDecoration(
        color: SkillXColors.surfaceSoft,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: [
          Text(
            value.toString(),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: SkillXColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBox() {
    return Container(
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: SkillXColors.border,
        ),
      ),
      child: TextField(
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
        style: const TextStyle(
          color: SkillXColors.ink,
          fontSize: 13,
        ),
        decoration: InputDecoration(
          hintText:
              'Search by name, email, role or status',
          hintStyle: const TextStyle(
            color: SkillXColors.textSecondary,
            fontSize: 12,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: SkillXColors.blue,
          ),
          suffixIcon: _searchQuery.isEmpty
              ? null
              : IconButton(
                  onPressed: () {
                    setState(() {
                      _searchQuery = '';
                    });
                  },
                  icon: const Icon(
                    Icons.clear_rounded,
                    color: SkillXColors.textSecondary,
                  ),
                ),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 15,
          ),
        ),
      ),
    );
  }

  Widget _buildResultsHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 4,
      ),
      child: Row(
        children: [
          const Text(
            'Users',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: SkillXColors.ink,
            ),
          ),

          const Spacer(),

          Text(
            '${_filteredUsers.length} result${_filteredUsers.length == 1 ? '' : 's'}',
            style: const TextStyle(
              fontSize: 11,
              color: SkillXColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(
    Map<String, dynamic> user,
  ) {
    final name =
        user['full_name']?.toString() ??
            'Unknown User';

    final email =
        user['email']?.toString() ??
            '';

    final role =
        user['role']?.toString() ??
            'student';

    final status =
        user['account_status']?.toString() ??
            'active';

    final normalizedRole =
        role.toLowerCase();

    final normalizedStatus =
        status.toLowerCase();

    final isAdmin =
        normalizedRole == 'admin';

    final isActive =
        normalizedStatus == 'active';

    return StaggeredReveal(
      index:
          _filteredUsers.indexOf(user),
      child: SkillXCard(
        margin: const EdgeInsets.only(
          bottom: 10,
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                SkillXAvatar(
                  name: name,
                  radius: 24,
                  gradient: isAdmin
                      ? SkillXColors.gradientPurplePink
                      : SkillXColors.gradientBluePurple,
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow:
                            TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: SkillXColors.ink,
                        ),
                      ),

                      const SizedBox(height: 3),

                      Text(
                        email,
                        maxLines: 1,
                        overflow:
                            TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: SkillXColors.textSecondary,
                        ),
                      ),

                      const SizedBox(height: 7),

                      Row(
                        children: [
                          _buildBadge(
                            isAdmin
                                ? 'ADMIN'
                                : 'STUDENT',
                            isAdmin
                                ? SkillXColors.purple
                                : SkillXColors.blue,
                          ),

                          const SizedBox(width: 6),

                          _buildBadge(
                            isActive
                                ? 'ACTIVE'
                                : 'INACTIVE',
                            isActive
                                ? SkillXColors.green
                                : SkillXColors.orange,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                IconButton(
                  onPressed: () {
                    _showUserDetails(user);
                  },
                  tooltip: 'View details',
                  icon: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: SkillXColors.blue
                          .withValues(alpha: 0.1),
                      borderRadius:
                          BorderRadius.circular(11),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.info_outline_rounded,
                      color: SkillXColors.blue,
                      size: 19,
                    ),
                  ),
                ),
              ],
            ),

            if (!isAdmin) ...[
              const SizedBox(height: 12),

              const Divider(
                height: 1,
                color: SkillXColors.border,
              ),

              const SizedBox(height: 11),

              Row(
                children: [
                  Icon(
                    isActive
                        ? Icons.check_circle_outline
                        : Icons.pause_circle_outline,
                    size: 17,
                    color: isActive
                        ? SkillXColors.green
                        : SkillXColors.orange,
                  ),

                  const SizedBox(width: 7),

                  Expanded(
                    child: Text(
                      isActive
                          ? 'Account is currently active'
                          : 'Account is currently inactive',
                      style: const TextStyle(
                        fontSize: 11,
                        color: SkillXColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),

                  TextButton(
                    onPressed: () {
                      _confirmStatusChange(
                        user,
                        isActive,
                      );
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: isActive
                          ? SkillXColors.red
                          : SkillXColors.green,
                      padding:
                          const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                    ),
                    child: Text(
                      isActive
                          ? 'Deactivate'
                          : 'Activate',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBadge(
    String text,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(
          alpha: 0.12,
        ),
        borderRadius:
            BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 8,
          fontWeight: FontWeight.w900,
          color: color,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    String label,
    String value,
    IconData icon,
  ) {
    return Container(
      margin: const EdgeInsets.only(
        bottom: 9,
      ),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: SkillXColors.surfaceSoft,
        borderRadius:
            BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: SkillXColors.linear(
                SkillXColors.gradientCyanBlue,
              ),
              borderRadius:
                  BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              size: 18,
              color: Colors.white,
            ),
          ),

          const SizedBox(width: 10),

          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: SkillXColors.textSecondary,
              ),
            ),
          ),

          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow:
                  TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: SkillXColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final searching =
        _searchQuery.trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(
        top: 5,
      ),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: SkillXColors.surface,
        borderRadius:
            BorderRadius.circular(21),
        border: Border.all(
          color: SkillXColors.border,
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              gradient: SkillXColors.linear(
                searching
                    ? SkillXColors.gradientOrangePink
                    : SkillXColors.gradientBluePurple,
              ),
              borderRadius:
                  BorderRadius.circular(22),
            ),
            alignment: Alignment.center,
            child: Icon(
              searching
                  ? Icons.search_off_rounded
                  : Icons.people_outline_rounded,
              size: 34,
              color: Colors.white,
            ),
          ),

          const SizedBox(height: 17),

          Text(
            searching
                ? 'No matching users'
                : 'No users found',
            style: SkillXTypography.titleMedium.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: SkillXColors.ink,
            ),
          ),

          const SizedBox(height: 7),

          Text(
            searching
                ? 'Try searching with a different name or email.'
                : 'There are currently no registered users.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: SkillXColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}