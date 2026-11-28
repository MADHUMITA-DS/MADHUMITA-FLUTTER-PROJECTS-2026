import 'package:flutter/material.dart';
import '../models/models.dart';
import '../repositories/achievement_repository.dart';
import '../repositories/habit_repository.dart';
import '../repositories/user_repository.dart';
import '../theme/app_colors.dart';

/// Screen showcasing gamified luxury achievements, milestones, and XP progression
class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  final AchievementRepository _achRepo = AchievementRepository();
  final HabitRepository _habitRepo = HabitRepository();
  final UserRepository _userRepo = UserRepository();

  List<Achievement> _achievements = [];
  List<Habit> _habits = [];
  UserProfile? _profile;
  String _selectedFilter = 'all';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAchievements();
  }

  Future<void> _loadAchievements() async {
    final user = await _userRepo.getActiveUserProfile();
    if (user == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    final habits = await _habitRepo.getHabitsForUser(user.id);
    final achs = await _achRepo.getAchievementsForUser(user.id);

    if (mounted) {
      setState(() {
        _profile = user;
        _habits = habits;
        _achievements = achs;
        _isLoading = false;
      });
    }
  }

  Color _tierColor(String tier) {
    switch (tier.toLowerCase()) {
      case 'bronze':
        return AppColors.bronze;
      case 'silver':
        return AppColors.silver;
      case 'gold':
        return AppColors.gold;
      case 'emerald':
        return AppColors.emeraldTier;
      default:
        return AppColors.forestEmerald;
    }
  }

  List<Achievement> get _filtered {
    if (_selectedFilter == 'all') return _achievements;
    if (_selectedFilter == 'unlocked') return _achievements.where((a) => a.unlocked).toList();
    return _achievements.where((a) => a.tier.toLowerCase() == _selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final cardBorder = isDark ? AppColors.borderDark : AppColors.borderLight;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.forestEmerald));
    }

    final unlockedCount = _achievements.where((a) => a.unlocked).length;
    final totalAchs = _achievements.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Earth Achievements', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
      ),
      body: RefreshIndicator(
        color: AppColors.forestEmerald,
        onRefresh: _loadAchievements,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Trophy Banner
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF1B2F21), const Color(0xFF101C14)]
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
                    // Framed Trophy Illustration
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.gold, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.gold.withValues(alpha: 0.35),
                            blurRadius: 16,
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          'assets/illustrations/onboarding_trophy.jpg',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(child: Text('🏆', style: TextStyle(fontSize: 38))),
                        ),
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _profile?.rankTitle ?? 'Eco Pioneer',
                            style: const TextStyle(
                              color: AppColors.gold,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$unlockedCount of $totalAchs Unlocked',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Total XP: ${_profile?.xp ?? 0} • Level ${_profile?.level ?? 1}',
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
              const SizedBox(height: 16),

              // Filter Chips
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _filterChip('all', 'All'),
                    _filterChip('unlocked', 'Unlocked ($unlockedCount)'),
                    _filterChip('bronze', 'Bronze'),
                    _filterChip('silver', 'Silver'),
                    _filterChip('gold', 'Gold'),
                    _filterChip('emerald', 'Emerald'),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Achievement Cards List
              ..._filtered.map((ach) {
                final progress = _achRepo.getProgressForAchievement(ach, _habits);
                final ratio = (progress / ach.requiredProgress).clamp(0.0, 1.0);
                final tierColor = _tierColor(ach.tier);

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: ach.unlocked ? tierColor.withValues(alpha: 0.5) : cardBorder,
                      width: ach.unlocked ? 1.5 : 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: ach.unlocked
                            ? tierColor.withValues(alpha: isDark ? 0.2 : 0.08)
                            : Colors.black.withValues(alpha: isDark ? 0.2 : 0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Emoji Badge with Glow
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ach.unlocked
                              ? tierColor.withValues(alpha: isDark ? 0.25 : 0.15)
                              : (isDark ? const Color(0xFF1E2822) : const Color(0xFFEFF3F0)),
                          border: Border.all(
                            color: ach.unlocked ? tierColor : (isDark ? Colors.white12 : Colors.black12),
                          ),
                        ),
                        child: Center(
                          child: Text(
                            ach.emoji,
                            style: TextStyle(fontSize: 24, color: ach.unlocked ? null : Colors.black38),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),

                      // Content
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    ach.title,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: isDark ? Colors.white : AppColors.forestDeep,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: tierColor.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    ach.tier.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: tierColor,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              ach.description,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Progress Bar
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(5),
                                    child: LinearProgressIndicator(
                                      value: ratio,
                                      minHeight: 6,
                                      backgroundColor: isDark ? const Color(0xFF1E2B22) : const Color(0xFFE8EFEA),
                                      color: ach.unlocked ? tierColor : AppColors.forestEmerald,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  ach.unlocked ? 'COMPLETED' : '$progress / ${ach.requiredProgress}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: ach.unlocked
                                        ? tierColor
                                        : (isDark ? Colors.white54 : Colors.black54),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _filterChip(String id, String label) {
    final isSelected = _selectedFilter == id;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: isSelected,
        showCheckmark: false,
        label: Text(label),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          color: isSelected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimaryLight),
        ),
        backgroundColor: isDark ? const Color(0xFF18261E) : const Color(0xFFEFF5F0),
        selectedColor: AppColors.forestEmerald,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isSelected ? AppColors.forestEmerald : (isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
        ),
        onSelected: (_) => setState(() => _selectedFilter = id),
      ),
    );
  }
}
