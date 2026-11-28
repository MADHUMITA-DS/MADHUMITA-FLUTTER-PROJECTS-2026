import 'package:flutter/material.dart';
import '../models/models.dart';
import '../repositories/habit_repository.dart';
import '../repositories/settings_repository.dart';
import '../repositories/stats_repository.dart';
import '../repositories/user_repository.dart';
import '../theme/app_colors.dart';
import 'auth_screen.dart';

/// User profile and application settings screen
class ProfileScreen extends StatefulWidget {
  final Function(bool) onThemeChanged;

  const ProfileScreen({super.key, required this.onThemeChanged});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final UserRepository _userRepo = UserRepository();
  final SettingsRepository _settingsRepo = SettingsRepository();
  final HabitRepository _habitRepo = HabitRepository();
  final StatsRepository _statsRepo = StatsRepository();

  UserProfile? _profile;
  AppSettings _settings = AppSettings();
  List<Habit> _habits = [];
  Map<String, dynamic>? _impactData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfileAndSettings();
  }

  Future<void> _loadProfileAndSettings() async {
    try {
      final user = await _userRepo.getActiveUserProfile();
      if (user == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final settings = await _settingsRepo.getSettings(user.id);
      final habits = await _habitRepo.getHabitsForUser(user.id);
      final impact = await _statsRepo.getEnvironmentalImpact(user.id, habits);

      if (mounted) {
        setState(() {
          _profile = user;
          _settings = settings;
          _habits = habits;
          _impactData = impact;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('[Profile] Error loading data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateDarkMode(bool value) async {
    if (_profile == null) return;
    setState(() {
      _settings = _settings.copyWith(darkModeEnabled: value);
    });
    await _settingsRepo.saveSettings(_settings);
    widget.onThemeChanged(value);
  }

  Future<void> _updateNotifications(bool value) async {
    setState(() {
      _settings = _settings.copyWith(notificationsEnabled: value);
    });
    await _settingsRepo.saveSettings(_settings);
  }

  Future<void> _updateSound(bool value) async {
    setState(() {
      _settings = _settings.copyWith(soundEnabled: value);
    });
    await _settingsRepo.saveSettings(_settings);
  }

  Future<void> _editProfileDialog() async {
    if (_profile == null) return;

    final nameCtrl = TextEditingController(text: _profile!.name);
    String selectedAvatar = _profile!.avatarEmoji;
    final avatars = ['🌱', '🌿', '🌳', '🌺', '🌍', '💧', '⚡', '🚲'];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Edit Profile'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: 16),
              const Text('Avatar Emoji', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: avatars.map((em) {
                  final isSel = selectedAvatar == em;
                  return GestureDetector(
                    onTap: () => setDlgState(() => selectedAvatar = em),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isSel ? AppColors.forestEmerald : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(em, style: const TextStyle(fontSize: 22)),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final newName = nameCtrl.text.trim();
                if (newName.isNotEmpty) {
                  await _userRepo.updateProfile(name: newName, avatarEmoji: selectedAvatar);
                  if (ctx.mounted) Navigator.pop(ctx);
                  _loadProfileAndSettings();
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Sign Out?'),
        content: const Text('Are you sure you want to sign out of Green Habit Tracker? Your local SQLite data is safely preserved.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade700),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _userRepo.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => AuthScreen(onThemeChanged: widget.onThemeChanged)),
        (route) => false,
      );
    }
  }

  Future<void> _handleResetDefaults() async {
    if (_profile == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Re-seed Default Habits?'),
        content: const Text('This will ensure all 5 curated starter eco habits exist in your habit list.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Re-seed'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _habitRepo.seedDefaultHabits(_profile!.id);
      _loadProfileAndSettings();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Starter habits verified in your garden!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final cardBorder = isDark ? AppColors.borderDark : AppColors.borderLight;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.forestEmerald));
    }

    final totalCompleted = _impactData?['totalCompletions'] ?? 0;
    final maxStreak = _habits.fold<int>(0, (max, h) => h.currentStreak > max ? h.currentStreak : max);
    final longestStreak = _habits.fold<int>(0, (max, h) => h.longestStreak > max ? h.longestStreak : max);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile & Settings', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Profile',
            onPressed: _editProfileDialog,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        child: Column(
          children: [
            // Profile Card Header
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: cardBorder),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.03),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Avatar with level ring
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 90,
                        height: 90,
                        child: CircularProgressIndicator(
                          value: _profile?.levelProgress ?? 0.0,
                          strokeWidth: 5,
                          backgroundColor: isDark ? const Color(0xFF1E2F23) : const Color(0xFFE8EFEA),
                          color: AppColors.forestEmerald,
                        ),
                      ),
                      Container(
                        width: 74,
                        height: 74,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.mintLight,
                        ),
                        child: Center(
                          child: Text(
                            _profile?.avatarEmoji ?? '🌱',
                            style: const TextStyle(fontSize: 36),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Name & Rank
                  Text(
                    _profile?.name ?? 'Eco Explorer',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : AppColors.forestDeep,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.forestEmerald.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _profile?.rankTitle ?? 'Eco Pioneer',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.forestEmerald,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _profile?.email ?? '',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Quick Stats Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _profileMetric('Habits', '${_habits.length}', isDark),
                      _dividerVertical(isDark),
                      _profileMetric('Completions', '$totalCompleted', isDark),
                      _dividerVertical(isDark),
                      _profileMetric('Streak', '$maxStreak d', isDark),
                      _dividerVertical(isDark),
                      _profileMetric('Best', '$longestStreak d', isDark),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Settings Group: Preferences
            _sectionHeader('Preferences', isDark),
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cardBorder),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Dark Mode', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Toggle between sleek dark and nature light', style: TextStyle(fontSize: 11)),
                    secondary: const Icon(Icons.dark_mode_outlined, color: AppColors.forestEmerald),
                    value: _settings.darkModeEnabled,
                    activeTrackColor: AppColors.forestEmerald,
                    onChanged: _updateDarkMode,
                  ),
                  Divider(height: 1, color: cardBorder),
                  SwitchListTile(
                    title: const Text('Habit Notifications', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Receive daily habit prompts and check-ins', style: TextStyle(fontSize: 11)),
                    secondary: const Icon(Icons.notifications_outlined, color: AppColors.forestEmerald),
                    value: _settings.notificationsEnabled,
                    activeTrackColor: AppColors.forestEmerald,
                    onChanged: _updateNotifications,
                  ),
                  Divider(height: 1, color: cardBorder),
                  SwitchListTile(
                    title: const Text('Sound Feedback', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Play subtle tones when completing eco habits', style: TextStyle(fontSize: 11)),
                    secondary: const Icon(Icons.volume_up_outlined, color: AppColors.forestEmerald),
                    value: _settings.soundEnabled,
                    activeTrackColor: AppColors.forestEmerald,
                    onChanged: _updateSound,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Settings Group: Data & Maintenance
            _sectionHeader('Data & Storage', isDark),
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cardBorder),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.storage_outlined, color: AppColors.forestEmerald),
                    title: const Text('Database Engine', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('SQLite Relational Engine (Offline-First)', style: TextStyle(fontSize: 11)),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.forestEmerald.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text('ACTIVE', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.forestEmerald)),
                    ),
                  ),
                  Divider(height: 1, color: cardBorder),
                  ListTile(
                    leading: const Icon(Icons.restart_alt, color: AppColors.forestEmerald),
                    title: const Text('Verify Starter Habits', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('Re-seed default eco habits if needed', style: TextStyle(fontSize: 11)),
                    trailing: const Icon(Icons.chevron_right, size: 20),
                    onTap: _handleResetDefaults,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Settings Group: About & Sign Out
            _sectionHeader('Account', isDark),
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cardBorder),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.info_outline, color: AppColors.forestEmerald),
                    title: const Text('About Green Habit Tracker', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: const Text('v1.0.0 Commercial Production Release', style: TextStyle(fontSize: 11)),
                    onTap: () {
                      showAboutDialog(
                        context: context,
                        applicationName: 'Green Habit Tracker',
                        applicationVersion: '1.0.0',
                        applicationIcon: Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset('assets/icons/app_logo.jpg'),
                          ),
                        ),
                        children: const [
                          Text('A professional commercial-grade eco habit tracking application powered by SQLite.'),
                        ],
                      );
                    },
                  ),
                  Divider(height: 1, color: cardBorder),
                  ListTile(
                    leading: Icon(Icons.logout, color: Colors.red.shade700),
                    title: Text('Sign Out', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.red.shade700)),
                    onTap: _handleLogout,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: isDark ? AppColors.textSecondaryDark : AppColors.forestDeep,
          ),
        ),
      ),
    );
  }

  Widget _profileMetric(String label, String value, bool isDark) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: isDark ? Colors.white : AppColors.forestDeep,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
          ),
        ),
      ],
    );
  }

  Widget _dividerVertical(bool isDark) {
    return Container(
      width: 1,
      height: 24,
      color: isDark ? Colors.white12 : Colors.black12,
    );
  }
}
