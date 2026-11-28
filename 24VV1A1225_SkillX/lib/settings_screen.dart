import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'edit_profile_screen.dart';
import 'login_screen.dart';
import 'theme/skillx_colors.dart';
import 'theme/skillx_typography.dart';
import 'widgets/skillx_animation.dart';
import 'widgets/skillx_ui.dart';

class SettingsScreen extends StatefulWidget {
  final String userName;
  final String userEmail;

  const SettingsScreen({
    super.key,
    required this.userName,
    required this.userEmail,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;

  String _name = '';
  String _email = '';
  String _bio = '';
  String _college = '';
  String _department = '';
  String _yearOfStudy = '';

  bool _notificationsEnabled = true;
  bool _loadingSettings = true;
  bool _loadingBlockedUsers = true;

  List<Map<String, dynamic>> _blockedUsers = [];

  @override
  void initState() {
    super.initState();

    _name = widget.userName;
    _email = widget.userEmail;

    _loadProfile();
    _loadSettings();
    _loadBlockedUsers();
  }

  Future<void> _loadProfile() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) return;

    try {
      final profile = await _supabase
          .from('profiles')
          .select(
            'full_name, email, bio, college, department, year_of_study',
          )
          .eq('id', currentUser.id)
          .maybeSingle();

      if (!mounted || profile == null) return;

      setState(() {
        _name =
            profile['full_name']?.toString() ?? widget.userName;

        _email =
            profile['email']?.toString() ??
            currentUser.email ??
            widget.userEmail;

        _bio = profile['bio']?.toString() ?? '';

        _college = profile['college']?.toString() ?? '';

        _department =
            profile['department']?.toString() ?? '';

        _yearOfStudy =
            profile['year_of_study']?.toString() ?? '';
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _email = currentUser.email ?? widget.userEmail;
      });
    }
  }

  Future<void> _loadSettings() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      if (mounted) {
        setState(() {
          _loadingSettings = false;
        });
      }
      return;
    }

    try {
      final settings = await _supabase
          .from('user_settings')
          .select(
            'notifications_enabled, show_online_status, profile_visibility',
          )
          .eq('user_id', currentUser.id)
          .maybeSingle();

      if (settings == null) {
        await _supabase.from('user_settings').insert({
          'user_id': currentUser.id,
          'notifications_enabled': true,
          'show_online_status': true,
          'profile_visibility': 'public',
        });
      }

      if (!mounted) return;

      setState(() {
        _notificationsEnabled =
            settings?['notifications_enabled'] == true;

        _loadingSettings = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loadingSettings = false;
      });
    }
  }

  Future<void> _updateNotifications(bool value) async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) return;

    final oldValue = _notificationsEnabled;

    setState(() {
      _notificationsEnabled = value;
    });

    try {
      await _supabase.from('user_settings').upsert(
        {
          'user_id': currentUser.id,
          'notifications_enabled': value,
        },
        onConflict: 'user_id',
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _notificationsEnabled = oldValue;
      });

      _showMessage(
        'Unable to update notification setting: $e',
        isError: true,
      );
    }
  }

  Future<void> _loadBlockedUsers() async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) {
      if (mounted) {
        setState(() {
          _loadingBlockedUsers = false;
        });
      }
      return;
    }

    try {
      final blockedRows = await _supabase
          .from('blocked_users')
          .select('blocked_user_id, created_at')
          .eq('blocker_id', currentUser.id)
          .order('created_at', ascending: false);

      final blockedIds = blockedRows
          .map(
            (row) => row['blocked_user_id']?.toString(),
          )
          .whereType<String>()
          .toList();

      if (blockedIds.isEmpty) {
        if (!mounted) return;

        setState(() {
          _blockedUsers = [];
          _loadingBlockedUsers = false;
        });

        return;
      }

      final profiles = await _supabase
          .from('profiles')
          .select(
            'id, full_name, email, profile_image',
          )
          .inFilter('id', blockedIds);

      final profileMap = <String, Map<String, dynamic>>{};

      for (final profile in profiles) {
        final id = profile['id']?.toString();

        if (id != null) {
          profileMap[id] =
              Map<String, dynamic>.from(profile);
        }
      }

      final result = <Map<String, dynamic>>[];

      for (final row in blockedRows) {
        final blockedId =
            row['blocked_user_id']?.toString();

        if (blockedId == null) continue;

        final profile = profileMap[blockedId];

        result.add({
          'user_id': blockedId,
          'full_name':
              profile?['full_name']?.toString() ??
                  'Unknown User',
          'email':
              profile?['email']?.toString() ?? '',
          'profile_image':
              profile?['profile_image']?.toString(),
        });
      }

      if (!mounted) return;

      setState(() {
        _blockedUsers = result;
        _loadingBlockedUsers = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _blockedUsers = [];
        _loadingBlockedUsers = false;
      });
    }
  }

  Future<void> _unblockUser(String blockedUserId) async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) return;

    try {
      await _supabase
          .from('blocked_users')
          .delete()
          .eq('blocker_id', currentUser.id)
          .eq('blocked_user_id', blockedUserId);

      await _loadBlockedUsers();

      if (!mounted) return;

      _showMessage(
        'User unblocked successfully.',
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;

      _showMessage(
        'Unable to unblock user: ${e.message}',
        isError: true,
      );
    } catch (_) {
      if (!mounted) return;

      _showMessage(
        'Unable to unblock user.',
        isError: true,
      );
    }
  }

  Future<void> _openBlockedUsers() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _BlockedUsersPage(
          blockedUsers: _blockedUsers,
          onUnblock: _unblockUser,
        ),
      ),
    );

    await _loadBlockedUsers();
  }

  Future<void> _openEditProfile() async {
    final result =
        await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          name: _name,
          bio: _bio,
          college: _college,
          department: _department,
          yearOfStudy: _yearOfStudy,
        ),
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      _name =
          result['name']?.toString() ?? _name;

      _bio =
          result['bio']?.toString() ?? _bio;

      _college =
          result['college']?.toString() ?? _college;

      _department =
          result['department']?.toString() ??
          _department;

      _yearOfStudy =
          result['year']?.toString() ??
          _yearOfStudy;
    });

    await _loadProfile();
  }

  void _showLogoutDialog() {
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
          title: const Text(
            'Log out?',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: SkillXColors.ink,
            ),
          ),
          content: const Text(
            'Are you sure you want to log out of SkillX?',
            style: TextStyle(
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
              onPressed: () async {
                Navigator.pop(dialogContext);

                try {
                  await _supabase.auth.signOut();

                  if (!mounted) return;

                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) => const LoginScreen(),
                    ),
                    (route) => false,
                  );
                } catch (e) {
                  if (!mounted) return;

                  _showMessage(
                    'Unable to log out: $e',
                    isError: true,
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: SkillXColors.blue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Log out',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteAccount(
    BuildContext dialogContext,
  ) async {
    final currentUser = _supabase.auth.currentUser;

    if (currentUser == null) return;

    try {
      await _supabase.rpc(
        'delete_my_account',
      );

      await _supabase.auth.signOut();

      if (!mounted || !dialogContext.mounted) {
        return;
      }

      Navigator.of(dialogContext).pop();

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );
    } on PostgrestException catch (e) {
      if (!mounted || !dialogContext.mounted) {
        return;
      }

      Navigator.of(dialogContext).pop();

      _showMessage(
        'Unable to delete account: ${e.message}',
        isError: true,
      );
    } catch (_) {
      if (!mounted || !dialogContext.mounted) {
        return;
      }

      Navigator.of(dialogContext).pop();

      _showMessage(
        'Unable to delete account.',
        isError: true,
      );
    }
  }

  void _showDeleteAccountDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        bool deleting = false;

        return StatefulBuilder(
          builder: (
            context,
            setDialogState,
          ) {
            return AlertDialog(
              backgroundColor: SkillXColors.surface,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: const BorderSide(
                  color: SkillXColors.border,
                ),
              ),
              title: const Text(
                'Delete account?',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: SkillXColors.ink,
                ),
              ),
              content: const Text(
                'This permanently deletes your SkillX account and associated data. This action cannot be undone.',
                style: TextStyle(
                  color: SkillXColors.textSecondary,
                  height: 1.4,
                ),
              ),
              actions: [
                TextButton(
                  onPressed: deleting
                      ? null
                      : () {
                          Navigator.pop(dialogContext);
                        },
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: SkillXColors.textSecondary,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: deleting
                      ? null
                      : () async {
                          setDialogState(() {
                            deleting = true;
                          });

                          await _deleteAccount(
                            dialogContext,
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SkillXColors.red,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: deleting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child:
                              CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Delete',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showMessage(
    String message, {
    bool isError = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor:
              isError
                  ? SkillXColors.red
                  : SkillXColors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Text(
            message,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: AppBar(
        backgroundColor: SkillXColors.background,
        foregroundColor: SkillXColors.ink,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(
                  SkillXColors.gradientPurplePink,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.settings_rounded,
                size: 21,
                color: Colors.white,
              ),
            ),
            Text(
              'Settings',
              style: SkillXTypography.headlineSmall.copyWith(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: SkillXColors.ink,
              ),
            ),
          ],
        ),
      ),
      body: _loadingSettings
          ? const Center(
              child: CircularProgressIndicator(
                color: SkillXColors.blue,
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                16,
                8,
                16,
                32,
              ),
              children: [
                _buildProfileHeader(),
                const SizedBox(height: 22),
                _buildSectionTitle('Account'),
                _buildSettingsCard(
                  children: [
                    _buildSettingsTile(
                      icon: Icons.person_outline,
                      title: 'Edit Profile',
                      subtitle:
                          'Update your personal information',
                      onTap: _openEditProfile,
                    ),
                    _buildDivider(),
                    _buildSettingsTile(
                      icon: Icons.block_outlined,
                      title: 'Blocked Users',
                      subtitle: _loadingBlockedUsers
                          ? 'Loading...'
                          : _blockedUsers.isEmpty
                              ? 'No blocked users'
                              : '${_blockedUsers.length} blocked user${_blockedUsers.length == 1 ? '' : 's'}',
                      onTap: _openBlockedUsers,
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _buildSectionTitle('Notifications'),
                _buildSettingsCard(
                  children: [
                    SwitchListTile.adaptive(
                      contentPadding:
                          const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 5,
                      ),
                      secondary: Container(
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
                          Icons.notifications_none_rounded,
                          color: Colors.white,
                        ),
                      ),
                      title: const Text(
                        'Notifications',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: SkillXColors.ink,
                        ),
                      ),
                      subtitle: const Padding(
                        padding: EdgeInsets.only(top: 3),
                        child: Text(
                          'Receive exchange, message and rating notifications',
                          style: TextStyle(
                            color: SkillXColors.textSecondary,
                            height: 1.3,
                          ),
                        ),
                      ),
                      value: _notificationsEnabled,
                      activeThumbColor: SkillXColors.blue,
                      activeTrackColor: SkillXColors.blue.withValues(alpha: 0.45),
                      onChanged: _updateNotifications,
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _buildSectionTitle('Support'),
                _buildSettingsCard(
                  children: [
                    _buildSettingsTile(
                      icon: Icons.help_outline,
                      title: 'Help & Support',
                      subtitle:
                          'Get help using SkillX',
                      onTap: _showHelpDialog,
                      iconColor: SkillXColors.purple,
                      iconGradient: SkillXColors.gradientPurplePink,
                    ),
                    _buildDivider(),
                    _buildSettingsTile(
                      icon: Icons.info_outline,
                      title: 'About SkillX',
                      subtitle:
                          'Student Skill Exchange Platform',
                      onTap: _showAboutDialog,
                      iconColor: SkillXColors.cyan,
                      iconGradient: SkillXColors.gradientCyanBlue,
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _buildSectionTitle('Account Actions'),
                _buildSettingsCard(
                  children: [
                    _buildSettingsTile(
                      icon: Icons.logout,
                      title: 'Log Out',
                      subtitle:
                          'Sign out from this device',
                      iconColor: SkillXColors.red,
                      titleColor: SkillXColors.red,
                      onTap: _showLogoutDialog,
                    ),
                    _buildDivider(),
                    _buildSettingsTile(
                      icon: Icons.delete_outline,
                      title: 'Delete Account',
                      subtitle:
                          'Permanently remove your SkillX data',
                      iconColor: SkillXColors.red,
                      titleColor: SkillXColors.red,
                      onTap: _showDeleteAccountDialog,
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Center(
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: SkillXColors.linear(
                        SkillXColors.gradientBluePurple,
                      ),
                      borderRadius:
                          BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_outlined,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                const Center(
                  child: Text(
                    'SkillX',
                    style: TextStyle(
                      color: SkillXColors.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                const Center(
                  child: Text(
                    'Skill Exchange Community Platform',
                    style: TextStyle(
                      color: SkillXColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildProfileHeader() {
    return SkillXCard(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          SkillXAvatar(
            name: _name.isEmpty ? 'User' : _name,
            radius: 31,
            gradient: SkillXColors.gradientBluePurple,
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  _name.isEmpty ? 'User' : _name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      SkillXTypography.titleLarge.copyWith(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: SkillXColors.ink,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      SkillXTypography.bodyMedium.copyWith(
                    color: SkillXColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: SkillXColors.surfaceSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.verified_rounded,
              color: SkillXColors.blue,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        left: 5,
        bottom: 9,
      ),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 15,
            decoration: BoxDecoration(
              gradient: SkillXColors.linear(
                SkillXColors.gradientBluePurple,
              ),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: SkillXColors.ink,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard({
    required List<Widget> children,
  }) {
    return SkillXCard(
      padding:
          EdgeInsets.zero,
      child: Column(
        children:
            children,
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color iconColor = SkillXColors.blue,
    Color titleColor = SkillXColors.ink,
    List<Color>? iconGradient,
  }) {
    final bool isDanger = iconColor == SkillXColors.red;

    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          gradient: iconGradient != null
              ? SkillXColors.linear(iconGradient)
              : null,
          color: iconGradient != null
              ? null
              : isDanger
                  ? SkillXColors.red.withValues(alpha: 0.12)
                  : SkillXColors.surfaceSoft,
          borderRadius: BorderRadius.circular(13),
        ),
        alignment: Alignment.center,
        child: Icon(
          icon,
          color: iconGradient != null
              ? Colors.white
              : iconColor,
          size: 22,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: titleColor,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Text(
          subtitle,
          style: const TextStyle(
            color: SkillXColors.textSecondary,
            fontSize: 13,
            height: 1.3,
          ),
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: SkillXColors.textSecondary,
        size: 22,
      ),
      onTap: onTap,
    );
  }

  Widget _buildDivider() {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 76,
      endIndent: 16,
      color: SkillXColors.border,
    );
  }

  void _showHelpDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: SkillXColors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Help & Support',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: SkillXColors.ink,
            ),
          ),
          content: const Text(
            'SkillX helps students find study partners and exchange skills with other students.',
            style: TextStyle(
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
                'Close',
                style: TextStyle(
                  color: SkillXColors.blue,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showAboutDialog() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: SkillXColors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'About SkillX',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: SkillXColors.ink,
            ),
          ),
          content: const Text(
            'SkillX is a Student Skill Exchange Community Platform built with Flutter and Supabase.',
            style: TextStyle(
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
                'Close',
                style: TextStyle(
                  color: SkillXColors.blue,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BlockedUsersPage extends StatelessWidget {
  final List<Map<String, dynamic>> blockedUsers;
  final Future<void> Function(String userId) onUnblock;

  const _BlockedUsersPage({
    required this.blockedUsers,
    required this.onUnblock,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SkillXColors.background,
      appBar: AppBar(
        backgroundColor: SkillXColors.background,
        foregroundColor: SkillXColors.ink,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                gradient: SkillXColors.linear(
                  SkillXColors.gradientOrangePink,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.block_rounded,
                size: 20,
                color: Colors.white,
              ),
            ),
            Text(
              'Blocked Users',
              style: SkillXTypography.headlineSmall.copyWith(
                fontWeight: FontWeight.w800,
                color: SkillXColors.ink,
              ),
            ),
          ],
        ),
      ),
      body: blockedUsers.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                const SizedBox(height: 120),
                SkillXEmptyState(
                  icon: Icons.block_outlined,
                  title: 'No blocked users',
                  message:
                      'Users you block will appear here.',
                  iconColor: SkillXColors.red,
                  iconGradient:
                      SkillXColors.gradientOrangePink,
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: blockedUsers.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: 11),
              itemBuilder: (
                context,
                index,
              ) {
                final user = blockedUsers[index];

                final userId =
                    user['user_id']?.toString() ?? '';

                final name =
                    user['full_name']?.toString() ??
                        'Unknown User';

                final email =
                    user['email']?.toString() ?? '';

                final profileImage =
                    user['profile_image']?.toString();

                return StaggeredReveal(
                  index: index,
                  child: SkillXCard(
                    padding:
                        const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        SkillXAvatar(
                          url: profileImage,
                          name: name,
                          radius: 23,
                          gradient:
                              SkillXColors.gradientOrangePink,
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
                                  fontWeight:
                                      FontWeight.w700,
                                  color:
                                      SkillXColors.ink,
                                ),
                              ),
                              if (email.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  email,
                                  maxLines: 1,
                                  overflow:
                                      TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: SkillXColors
                                        .textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: userId.isEmpty
                              ? null
                              : () => onUnblock(userId),
                          style:
                              OutlinedButton.styleFrom(
                            foregroundColor:
                                SkillXColors.red,
                            side: const BorderSide(
                              color: SkillXColors.red,
                            ),
                            shape:
                                RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(
                                12,
                              ),
                            ),
                            padding:
                                const EdgeInsets
                                    .symmetric(
                              horizontal: 13,
                              vertical: 9,
                            ),
                          ),
                          child: const Text(
                            'Unblock',
                            style: TextStyle(
                              fontWeight:
                                  FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}