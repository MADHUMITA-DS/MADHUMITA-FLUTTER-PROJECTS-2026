import 'package:flutter/material.dart';
import '../models/models.dart';
import '../repositories/achievement_repository.dart';
import '../repositories/habit_repository.dart';
import '../repositories/stats_repository.dart';
import '../repositories/user_repository.dart';
import '../theme/app_colors.dart';
import '../widgets/empty_state_widget.dart';
import '../widgets/habit_card.dart';
import '../widgets/impact_metric_card.dart';
import '../widgets/live_timer_modal.dart';
import '../widgets/progress_ring.dart';
import 'add_edit_habit_screen.dart';
import 'habit_detail_screen.dart';

/// Dashboard Tab: Real SQLite data, circular progress, streak stats, quest card & habit toggles
class TodayScreen extends StatefulWidget {
  final VoidCallback onNavigateToHabits;

  const TodayScreen({super.key, required this.onNavigateToHabits});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  final HabitRepository _habitRepo = HabitRepository();
  final UserRepository _userRepo = UserRepository();
  final StatsRepository _statsRepo = StatsRepository();
  final AchievementRepository _achRepo = AchievementRepository();

  List<Habit> _habits = [];
  UserProfile? _profile;
  Map<String, dynamic>? _impactData;
  bool _questCompleted = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      final user = await _userRepo.getActiveUserProfile();
      if (user == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final habits = await _habitRepo.getHabitsForUser(user.id);
      final impact = await _statsRepo.getEnvironmentalImpact(user.id, habits);
      final questDone = await _statsRepo.isQuestCompletedToday(user.id);

      if (mounted) {
        setState(() {
          _profile = user;
          _habits = habits;
          _impactData = impact;
          _questCompleted = questDone;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('[Dashboard] Error loading data: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String get _formattedDate {
    final now = DateTime.now();
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${days[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
  }

  Future<void> _toggleHabit(Habit habit) async {
    if (_profile == null) return;

    final updated = await _habitRepo.toggleCompletion(
      habitId: habit.id,
      userId: _profile!.id,
      date: DateTime.now(),
    );

    // Award XP if completed
    final wasAdded = updated.isCompletedToday();
    await _userRepo.addXP(wasAdded ? 10 : -10);

    // Check achievement unlock
    final allUpdated = await _habitRepo.getHabitsForUser(_profile!.id);
    final newlyUnlocked = await _achRepo.checkAndUnlockAchievements(
      userId: _profile!.id,
      habits: allUpdated,
    );

    // Reload state
    await _loadDashboardData();

    // Show achievement modal if unlocked
    if (newlyUnlocked.isNotEmpty && mounted) {
      _showAchievementUnlockedDialog(newlyUnlocked.first);
    }
  }

  void _showAchievementUnlockedDialog(Achievement ach) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Center(
          child: Column(
            children: [
              Text(ach.emoji, style: const TextStyle(fontSize: 48)),
              const SizedBox(height: 8),
              const Text('Achievement Unlocked!', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ],
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(ach.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 4),
            Text(ach.description, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.gold.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '+${ach.xpReward} XP Awarded',
                style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFB78103)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Awesome!', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _completeDailyQuest() async {
    if (_profile == null || _questCompleted) return;
    await _statsRepo.markQuestCompletedToday(_profile!.id);
    await _loadDashboardData();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppColors.forestEmerald,
        content: Text('🌟 Daily Eco Quest completed! +30 XP gained!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.forestEmerald));
    }

    final activeHabits = _habits.where((h) => !h.paused).toList();
    final completedCount = activeHabits.where((h) => h.isCompletedToday()).length;
    final totalCount = activeHabits.length;
    final completionRate = totalCount == 0 ? 0.0 : completedCount / totalCount;
    final remainingCount = totalCount - completedCount;

    // Real streaks calculation across all habits
    final maxStreak = _habits.fold<int>(0, (max, h) => h.currentStreak > max ? h.currentStreak : max);
    final longestStreakAllTime = _habits.fold<int>(0, (max, h) => h.longestStreak > max ? h.longestStreak : max);
    final totalCO2 = _impactData?['totalCO2Kg'] ?? 0.0;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.forestEmerald,
          onRefresh: _loadDashboardData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Bar (Greeting, Date, User Avatar & Live Stopwatch Button)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Row(
                    children: [
                      // Avatar with XP Ring
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.mintLight,
                          border: Border.all(color: AppColors.forestEmerald, width: 2),
                        ),
                        child: Center(
                          child: Text(
                            _profile?.avatarEmoji ?? '🌱',
                            style: const TextStyle(fontSize: 22),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Greeting & Date
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$_greeting, ${_profile?.name.split(' ').first ?? 'Friend'}',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : AppColors.forestDeep,
                                letterSpacing: -0.3,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _formattedDate,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Live Stopwatch Action Button
                      IconButton(
                        tooltip: 'Live Eco Action Timer',
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.forestEmerald.withValues(alpha: isDark ? 0.2 : 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.timer_outlined, color: AppColors.forestEmerald, size: 22),
                        ),
                        onPressed: () {
                          if (_profile != null) {
                            LiveTimerModal.show(
                              context,
                              userId: _profile!.id,
                              onSessionSaved: _loadDashboardData,
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),

                // Main Today's Progress Banner Card
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [const Color(0xFF193224), const Color(0xFF112217)]
                          : [AppColors.forestEmerald, AppColors.forestDeep],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.forestEmerald.withValues(alpha: 0.25),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Circular Progress Ring
                      CircularProgressRing(
                        percentage: completionRate,
                        size: 96,
                        strokeWidth: 10,
                        gradientColors: const [AppColors.mintLight, AppColors.mintSoft, Colors.white],
                        centerChild: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${(completionRate * 100).round()}%',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const Text(
                              'DONE',
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                                color: Colors.white70,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 20),

                      // Text Info & Stats
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'TODAY\'S RITUAL',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              completedCount == totalCount && totalCount > 0
                                  ? 'All habits completed! 🎉'
                                  : '$completedCount of $totalCount completed',
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              remainingCount == 0
                                  ? 'Outstanding commitment today!'
                                  : '$remainingCount habits remaining for today',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Metrics Row: Current Streak, Best Streak, All-time CO2
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Expanded(
                        child: ImpactMetricCard(
                          title: 'Current Streak',
                          value: '$maxStreak',
                          unit: 'days',
                          icon: Icons.local_fire_department,
                          color: AppColors.flame,
                          subtitle: '🔥 Active',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ImpactMetricCard(
                          title: 'Best Streak',
                          value: '$longestStreakAllTime',
                          unit: 'days',
                          icon: Icons.emoji_events,
                          color: AppColors.gold,
                          subtitle: '🏆 Record',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ImpactMetricCard(
                          title: 'CO₂ Saved',
                          value: totalCO2.toStringAsFixed(1),
                          unit: 'kg',
                          icon: Icons.eco,
                          color: AppColors.forestMedium,
                          subtitle: '🌱 Impact',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Daily Eco Quest Banner
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF17281D) : const Color(0xFFEAF5EC),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.forestEmerald.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.forestEmerald.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _questCompleted ? Icons.check_circle : Icons.star_border,
                          color: AppColors.forestEmerald,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Daily Eco Challenge',
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _questCompleted
                                  ? 'Completed for today! Earned +30 XP'
                                  : 'Turn off standby appliances and take a 5-min eco break.',
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!_questCompleted)
                        TextButton(
                          onPressed: _completeDailyQuest,
                          child: const Text('Claim +30 XP', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Habits Section Header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Today\'s Habits',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : AppColors.forestDeep,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: widget.onNavigateToHabits,
                        icon: const Icon(Icons.tune, size: 16),
                        label: const Text('Manage', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),

                // Habits List or Empty State
                if (activeHabits.isEmpty)
                  EmptyStateWidget(
                    title: 'No Habits Planted Yet',
                    description: 'Start building a healthier lifestyle today. Create your first sustainable habit!',
                    buttonText: 'Create Habit',
                    onAction: () async {
                      if (_profile != null) {
                        final added = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AddEditHabitScreen(userId: _profile!.id),
                          ),
                        );
                        if (added == true) _loadDashboardData();
                      }
                    },
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: activeHabits.length,
                    itemBuilder: (context, index) {
                      final habit = activeHabits[index];
                      return HabitCard(
                        habit: habit,
                        onToggle: () => _toggleHabit(habit),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => HabitDetailPage(habit: habit),
                            ),
                          );
                          _loadDashboardData();
                        },
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
