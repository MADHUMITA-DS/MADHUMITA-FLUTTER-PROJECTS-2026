import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/user_profile.dart';
import '../models/user_settings.dart';
import '../models/water_intake.dart';
import '../repositories/settings_repository.dart';
import '../repositories/user_repository.dart';
import '../repositories/water_repository.dart';
import '../services/hydration_service.dart';
import '../services/notification_service.dart';
import '../widgets/quick_add_button.dart';
import '../widgets/stat_card.dart';
import '../widgets/water_progress_widget.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  final UserProfile user;

  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      DashboardTab(user: widget.user),
      HistoryTab(user: widget.user),
      StatsTab(user: widget.user),
      ProfileTab(user: widget.user),
      SettingsTab(user: widget.user),
    ];

    return Scaffold(
      body: IndexedStack(index: _currentIndex, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_rounded),
            label: 'Stats',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class DashboardTab extends StatefulWidget {
  final UserProfile user;

  const DashboardTab({super.key, required this.user});

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  final WaterRepository _waterRepository = WaterRepository();
  final SettingsRepository _settingsRepository = SettingsRepository();
  final HydrationService _hydrationService = HydrationService();

  UserSettings? _settings;
  Map<String, dynamic>? _snapshot;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final settings = await _settingsRepository.getSettingsForUser(
      widget.user.id!,
    );
    if (settings == null) {
      final fallback = UserSettings(
        userId: widget.user.id!,
        dailyGoalMl: 2500,
        reminderEnabled: false,
        reminderIntervalMinutes: 90,
        themeMode: 'system',
        measurementUnit: 'ml',
        soundEnabled: true,
        vibrationEnabled: true,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await _settingsRepository.saveSettings(fallback);
      setState(() {
        _settings = fallback;
      });
    } else {
      setState(() => _settings = settings);
    }

    final snapshot = await _hydrationService.getDashboardSnapshot(
      widget.user.id!,
      widget.user,
      _settings ??
          UserSettings(
            userId: widget.user.id!,
            dailyGoalMl: 2500,
            reminderEnabled: false,
            reminderIntervalMinutes: 90,
            themeMode: 'system',
            measurementUnit: 'ml',
            soundEnabled: true,
            vibrationEnabled: true,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
    );

    if (!mounted) return;
    setState(() {
      _snapshot = snapshot;
      _isLoading = false;
    });
  }

  Future<void> _addWater(int amount) async {
    await _waterRepository.addWaterIntake(
      userId: widget.user.id!,
      amountMl: amount,
    );
    await _loadData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$amount ml added to today\'s intake'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _customAmount() async {
    final amountController = TextEditingController();
    final result = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Custom water amount'),
        content: TextField(
          controller: amountController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Amount in ml'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final value = int.tryParse(amountController.text);
              if (value != null && value > 0) {
                Navigator.pop(context, value);
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    if (result != null && result > 0) {
      await _addWater(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _settings == null || _snapshot == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final todayTotal = _snapshot!['todayTotal'] as int;
    final goal = _settings!.dailyGoalMl;
    final remaining = _snapshot!['remaining'] as int;
    final percentage = (_snapshot!['percentage'] as double).round();
    final streak = _snapshot!['currentStreak'] as int;
    final drinks = _snapshot!['dayDrinks'] as int;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Good ${_greetingText()},',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).textTheme.titleMedium?.color
                            ?.withValues(alpha: 0.75),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormat('EEEE, MMM d').format(DateTime.now()),
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              CircleAvatar(
                radius: 24,
                backgroundColor: Theme.of(context).colorScheme.primary
                    .withValues(alpha: 0.13),
                child: Text(
                  widget.user.name.isNotEmpty
                      ? widget.user.name[0].toUpperCase()
                      : 'W',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Center(
            child: WaterProgressWidget(consumed: todayTotal, goal: goal),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              '$remaining ml left',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          Center(
            child: Text(
              'Goal: $goal ml • $percentage% complete',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).textTheme.bodyMedium?.color
                    ?.withValues(alpha: 0.7),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: 'Remaining',
                  value: '${remaining}ml',
                  icon: Icons.water_drop_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  title: 'Today',
                  value: '$percentage%',
                  icon: Icons.percent_rounded,
                  color: const Color(0xFF4FC3F7),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  title: 'Drinks',
                  value: '$drinks',
                  icon: Icons.local_drink_rounded,
                  color: const Color(0xFF29B6F6),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  title: 'Streak',
                  value: '$streak days',
                  icon: Icons.whatshot_rounded,
                  color: const Color(0xFFFFB74D),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            'Quick add',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [100, 200, 250, 300, 500].map((amount) {
              return QuickAddButton(
                amount: amount,
                onPressed: () => _addWater(amount),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _customAmount,
              icon: const Icon(Icons.add),
              label: const Text('Custom amount'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              color: Theme.of(context).colorScheme.primary
                  .withValues(alpha: 0.06),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.tips_and_updates_rounded,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _snapshot!['suggestion'] as String,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'morning';
    if (hour < 18) return 'afternoon';
    return 'evening';
  }
}

class HistoryTab extends StatefulWidget {
  final UserProfile user;

  const HistoryTab({super.key, required this.user});

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  final WaterRepository _waterRepository = WaterRepository();
  final HydrationService _hydrationService = HydrationService();
  List<WaterIntake> _items = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final items = await _waterRepository.getAllForUser(widget.user.id!);
    setState(() => _items = _hydrationService.sortHistory(items));
  }

  @override
  Widget build(BuildContext context) {
    final grouped = _hydrationService.groupHistoryByDay(_items);
    final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 24, 18, 30),
        children: [
          Text(
            'Hydration history',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),
          if (dates.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'No water intake logged yet. Add your first glass above.',
                ),
              ),
            )
          else
            ...dates.map((dateKey) {
              final dayItems = grouped[dateKey]!;
              final total = dayItems.fold<int>(
                0,
                (value, item) => value + item.amountMl,
              );
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary
                        .withValues(alpha: 0.08),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          DateFormat('EEEE, MMM d')
                              .format(DateTime.parse('${dateKey}T12:00:00')),
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '$total ml',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...dayItems.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    DateFormat('h:mm a')
                                        .format(item.consumedAt),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  if (item.note != null &&
                                      item.note!.isNotEmpty)
                                    Text(
                                      item.note!,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              '${item.amountMl} ml',
                              style: Theme.of(context).textTheme.bodyLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            IconButton(
                              onPressed: () async {
                                await _waterRepository.deleteIntake(item.id!);
                                await _loadHistory();
                              },
                              icon: const Icon(Icons.delete_outline_rounded),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class StatsTab extends StatefulWidget {
  final UserProfile user;

  const StatsTab({super.key, required this.user});

  @override
  State<StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends State<StatsTab> {
  final SettingsRepository _settingsRepository = SettingsRepository();
  final WaterRepository _waterRepository = WaterRepository();
  final HydrationService _hydrationService = HydrationService();
  UserSettings? _settings;
  Map<String, dynamic>? _stats;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final settings = await _settingsRepository.getSettingsForUser(
      widget.user.id!,
    );
    if (settings == null) return;
    final todayTotal = await _waterRepository.getTotalForDate(
      widget.user.id!,
      DateTime.now(),
    );
    final weekly = await _waterRepository.getTotalThisWeek(widget.user.id!);
    final monthly = await _waterRepository.getTotalThisMonth(widget.user.id!);
    final totalAll = await _waterRepository.getTotalAllTime(widget.user.id!);
    final daysGoalMet = await _waterRepository.getGoalMetDays(
      widget.user.id!,
      settings.dailyGoalMl,
    );
    final currentStreak = await _hydrationService.getCurrentStreak(
      widget.user.id!,
      settings.dailyGoalMl,
    );
    final longestStreak = await _hydrationService.getLongestStreak(
      widget.user.id!,
      settings.dailyGoalMl,
    );
    setState(() {
      _settings = settings;
      _stats = {
        'todayTotal': todayTotal,
        'weekly': weekly,
        'monthly': monthly,
        'allTime': totalAll,
        'goalDays': daysGoalMet,
        'currentStreak': currentStreak,
        'longestStreak': longestStreak,
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_settings == null || _stats == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final weeklyAverage = _stats!['weekly'] / 7;
    final monthlyAverage = _stats!['monthly'] / 30;
    final recentData = [
      _waterRepository.getTotalForDate(
        widget.user.id!,
        DateTime.now().subtract(const Duration(days: 6)),
      ),
      _waterRepository.getTotalForDate(
        widget.user.id!,
        DateTime.now().subtract(const Duration(days: 5)),
      ),
      _waterRepository.getTotalForDate(
        widget.user.id!,
        DateTime.now().subtract(const Duration(days: 4)),
      ),
      _waterRepository.getTotalForDate(
        widget.user.id!,
        DateTime.now().subtract(const Duration(days: 3)),
      ),
      _waterRepository.getTotalForDate(
        widget.user.id!,
        DateTime.now().subtract(const Duration(days: 2)),
      ),
      _waterRepository.getTotalForDate(
        widget.user.id!,
        DateTime.now().subtract(const Duration(days: 1)),
      ),
      _waterRepository.getTotalForDate(widget.user.id!, DateTime.now()),
    ];

    return FutureBuilder<List<int>>(
      future: Future.wait(recentData),
      builder: (context, snapshot) {
        final values = snapshot.data ?? const [0, 0, 0, 0, 0, 0, 0];
        return RefreshIndicator(
          onRefresh: _loadStats,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 24, 18, 30),
            children: [
              Text(
                'Statistics',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              GridView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.45,
                ),
                children: [
                  StatCard(
                    title: 'Today',
                    value: '${_stats!['todayTotal']} ml',
                    icon: Icons.water_drop_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  StatCard(
                    title: 'Weekly avg',
                    value: '${weeklyAverage.round()} ml',
                    icon: Icons.calendar_view_week_rounded,
                    color: const Color(0xFF4FC3F7),
                  ),
                  StatCard(
                    title: 'Monthly avg',
                    value: '${monthlyAverage.round()} ml',
                    icon: Icons.calendar_month_rounded,
                    color: const Color(0xFF81D4FA),
                  ),
                  StatCard(
                    title: 'Goal days',
                    value: '${_stats!['goalDays']}',
                    icon: Icons.emoji_events_rounded,
                    color: const Color(0xFFFFCC80),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  color: Theme.of(context).cardColor,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Last 7 days',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 180,
                      child: CustomPaint(
                        painter: HydrationBarPainter(values: values),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              StatCard(
                title: 'All-time total',
                value: '${_stats!['allTime']} ml',
                icon: Icons.monitor_heart_rounded,
                color: const Color(0xFF7E57C2),
              ),
              const SizedBox(height: 12),
              StatCard(
                title: 'Current streak',
                value: '${_stats!['currentStreak']} days',
                icon: Icons.local_fire_department_rounded,
                color: const Color(0xFFFF7043),
              ),
              const SizedBox(height: 12),
              StatCard(
                title: 'Longest streak',
                value: '${_stats!['longestStreak']} days',
                icon: Icons.local_fire_department_rounded,
                color: const Color(0xFFFFA726),
              ),
            ],
          ),
        );
      },
    );
  }
}

class ProfileTab extends StatefulWidget {
  final UserProfile user;

  const ProfileTab({super.key, required this.user});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  final SettingsRepository _settingsRepository = SettingsRepository();
  final WaterRepository _waterRepository = WaterRepository();
  final HydrationService _hydrationService = HydrationService();
  UserSettings? _settings;
  int _average = 0;
  int _goalAchievedDays = 0;
  int _currentStreak = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final settings = await _settingsRepository.getSettingsForUser(
      widget.user.id!,
    );
    final all = await _waterRepository.getAllForUser(widget.user.id!);
    final average = all.isEmpty
        ? 0
        : all.fold<int>(0, (sum, intake) => sum + intake.amountMl) ~/
              all.length;
    final goalMet = await _waterRepository.getGoalMetDays(
      widget.user.id!,
      settings?.dailyGoalMl ?? 2500,
    );
    final currentStreak = settings == null
        ? 0
        : await _hydrationService.getCurrentStreak(
            widget.user.id!,
            settings.dailyGoalMl,
          );
    if (!mounted) return;
    setState(() {
      _settings =
          settings ??
          UserSettings(
            userId: widget.user.id!,
            dailyGoalMl: 2500,
            reminderEnabled: false,
            reminderIntervalMinutes: 90,
            themeMode: 'system',
            measurementUnit: 'ml',
            soundEnabled: true,
            vibrationEnabled: true,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          );
      _average = average;
      _goalAchievedDays = goalMet;
      _currentStreak = currentStreak;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settingsGoal = _settings?.dailyGoalMl ?? 2500;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 30),
      children: [
        Text(
          'Profile',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: theme.colorScheme.primary.withValues(
                  alpha: 0.12,
                ),
                child: Text(
                  widget.user.name.isNotEmpty
                      ? widget.user.name[0].toUpperCase()
                      : 'U',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.user.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.user.email,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        StatCard(
          title: 'Daily goal',
          value: '$settingsGoal ml',
          icon: Icons.track_changes_rounded,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 12),
        StatCard(
          title: 'Average intake',
          value: '$_average ml',
          icon: Icons.water_rounded,
          color: const Color(0xFF4DB6FF),
        ),
        const SizedBox(height: 12),
        StatCard(
          title: 'Goals achieved',
          value: '$_goalAchievedDays days',
          icon: Icons.check_circle_rounded,
          color: const Color(0xFF66BB6A),
        ),
        const SizedBox(height: 12),
        StatCard(
          title: 'Current streak',
          value: '$_currentStreak days',
          icon: Icons.local_fire_department_rounded,
          color: const Color(0xFFFF7043),
        ),
      ],
    );
  }
}

class SettingsTab extends StatefulWidget {
  final UserProfile user;

  const SettingsTab({super.key, required this.user});

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  final SettingsRepository _settingsRepository = SettingsRepository();
  final UserRepository _userRepository = UserRepository();
  final WaterRepository _waterRepository = WaterRepository();
  UserSettings? _settings;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await _settingsRepository.getSettingsForUser(
      widget.user.id!,
    );
    if (settings != null) {
      setState(() => _settings = settings);
    }
  }

  Future<void> _saveSettings() async {
    if (_settings == null) return;
    await _settingsRepository.saveSettings(_settings!);
    await NotificationService.scheduleDailyReminders(
      enabled: _settings!.reminderEnabled,
      startTime: _settings!.reminderStartTime ?? '09:00',
      endTime: _settings!.reminderEndTime ?? '20:00',
      intervalMinutes: _settings!.reminderIntervalMinutes,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Settings saved successfully')),
    );
  }

  Future<void> _clearTodaysEntries() async {
    final entries = await _waterRepository.getForDate(
      widget.user.id!,
      DateTime.now(),
    );
    for (final entry in entries) {
      await _waterRepository.deleteIntake(entry.id!);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Today\'s entries cleared')));
  }

  Future<void> _clearHistory() async {
    final all = await _waterRepository.getAllForUser(widget.user.id!);
    for (final entry in all) {
      await _waterRepository.deleteIntake(entry.id!);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Hydration history cleared')));
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This will permanently remove your profile and all hydration history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _userRepository.deleteUser(widget.user.id!);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_settings == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 30),
      children: [
        Text(
          'Settings',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 16),
        ListTile(
          title: const Text('Daily goal'),
          subtitle: Text('${_settings!.dailyGoalMl} ml'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () async {
            final goal = await showDialog<int>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Set daily goal'),
                content: TextField(
                  keyboardType: TextInputType.number,
                  onSubmitted: (value) {
                    final parsed = int.tryParse(value);
                    if (parsed != null && parsed > 0) {
                      Navigator.pop(ctx, parsed);
                    }
                  },
                  decoration: const InputDecoration(labelText: 'Goal in ml'),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            );
            if (goal != null) {
              setState(
                () => _settings = _settings!.copyWith(dailyGoalMl: goal),
              );
              await _saveSettings();
            }
          },
        ),
        SwitchListTile(
          title: const Text('Reminders enabled'),
          value: _settings!.reminderEnabled,
          onChanged: (value) => setState(
            () => _settings = _settings!.copyWith(reminderEnabled: value),
          ),
        ),
        ListTile(
          title: const Text('Reminder interval'),
          subtitle: Text('${_settings!.reminderIntervalMinutes} minutes'),
          trailing: const Icon(Icons.access_time_rounded),
          onTap: () {
            final options = [30, 60, 90, 120, 180];
            showDialog(
              context: context,
              builder: (ctx) => SimpleDialog(
                title: const Text('Select reminder interval'),
                children: options
                    .map(
                      (option) => SimpleDialogOption(
                        child: Text('$option minutes'),
                        onPressed: () {
                          setState(
                            () => _settings = _settings!.copyWith(
                              reminderIntervalMinutes: option,
                            ),
                          );
                          Navigator.pop(ctx);
                        },
                      ),
                    )
                    .toList(),
              ),
            );
          },
        ),
        ListTile(
          title: const Text('Theme'),
          subtitle: Text(_settings!.themeMode),
          onTap: () {
            final nextMode = _settings!.themeMode == 'light' ? 'dark' : 'light';
            setState(
              () => _settings = _settings!.copyWith(themeMode: nextMode),
            );
            _saveSettings();
          },
        ),
        const Divider(),
        ListTile(
          title: const Text('Clear today\'s entries'),
          trailing: const Icon(Icons.delete_outline_rounded),
          onTap: _clearTodaysEntries,
        ),
        ListTile(
          title: const Text('Clear history'),
          trailing: const Icon(Icons.restore_from_trash_rounded),
          onTap: _clearHistory,
        ),
        ListTile(
          title: const Text('Delete account'),
          trailing: const Icon(Icons.warning_amber_rounded),
          onTap: _deleteAccount,
        ),
        const Divider(),
        ListTile(
          title: const Text('Logout'),
          trailing: const Icon(Icons.logout_rounded),
          onTap: () async {
            final navigator = Navigator.of(context);
            await _userRepository.logout();
            if (!mounted) return;
            navigator.pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          },
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _saveSettings,
          icon: const Icon(Icons.save_rounded),
          label: const Text('Save settings'),
        ),
      ],
    );
  }
}

class HydrationBarPainter extends CustomPainter {
  final List<int> values;

  HydrationBarPainter({required this.values});

  @override
  void paint(Canvas canvas, Size size) {
    final maxValue = values.fold<int>(0, math.max) == 0
        ? 1
        : values.fold<int>(0, math.max);
    final barWidth = size.width / values.length * 0.7;
    final gap = size.width / values.length * 0.3;
    for (var i = 0; i < values.length; i++) {
      final value = values[i];
      final height = size.height * (value / maxValue);
      final left = i * (barWidth + gap) + 8;
      final rect = Rect.fromLTWH(left, size.height - height, barWidth, height);
      final paint = Paint()
        ..color = const Color(0xFF4FC3F7).withValues(alpha: 0.8);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(12)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
