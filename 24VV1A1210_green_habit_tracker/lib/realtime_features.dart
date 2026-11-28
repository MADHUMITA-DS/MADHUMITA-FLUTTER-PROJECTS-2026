import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';
import 'models.dart';
import 'services.dart';

// Brand tokens
const Color _primary = Color(0xFF2D6A4F);
const Color _primaryLight = Color(0xFF40916C);
const Color _accent = Color(0xFFD8F3DC);
const Color _textDark = Color(0xFF15221B);
const Color _textLight = Color(0xFF63756C);

// ============================================================
// 1. REAL-TIME LIVE ECO ACTION TIMER & STOPWATCH
// ============================================================

class EcoActivity {
  final String id;
  final String name;
  final String subtitle;
  final IconData icon;
  final double co2PerMin;
  final String resourceName;
  final double resourcePerMin;
  final String resourceUnit;
  final Color color;
  final String habitName;

  const EcoActivity({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.co2PerMin,
    required this.resourceName,
    required this.resourcePerMin,
    required this.resourceUnit,
    required this.color,
    required this.habitName,
  });
}

class EcoActionTimerModal extends StatefulWidget {
  final VoidCallback? onSessionSaved;

  const EcoActionTimerModal({super.key, this.onSessionSaved});

  static void show(BuildContext context, {VoidCallback? onSessionSaved}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => EcoActionTimerModal(onSessionSaved: onSessionSaved),
    );
  }

  @override
  State<EcoActionTimerModal> createState() => _EcoActionTimerModalState();
}

class _EcoActionTimerModalState extends State<EcoActionTimerModal> with SingleTickerProviderStateMixin {
  static const List<EcoActivity> activities = [
    EcoActivity(
      id: 'commute',
      name: 'Zero-Emission Commute',
      subtitle: 'Walking, Cycling, or Running',
      icon: Icons.directions_bike,
      co2PerMin: 0.035, // ~2.1 kg/hr
      resourceName: 'Active Energy',
      resourcePerMin: 7.5,
      resourceUnit: 'kcal',
      color: Color(0xFF2D6A4F),
      habitName: 'Walk or Cycle',
    ),
    EcoActivity(
      id: 'shower',
      name: 'Eco-Shower Stopwatch',
      subtitle: 'Reduce Shower Time (< 5 min)',
      icon: Icons.shower,
      co2PerMin: 0.040,
      resourceName: 'Water Saved',
      resourcePerMin: 9.5, // 9.5 L/min standard flow
      resourceUnit: 'L',
      color: Color(0xFF0077B6),
      habitName: 'Quick Eco Shower',
    ),
    EcoActivity(
      id: 'detox',
      name: 'Power Down & Digital Detox',
      subtitle: 'Screen-Free Standby Power Save',
      icon: Icons.power_off,
      co2PerMin: 0.008,
      resourceName: 'Clean Energy Saved',
      resourcePerMin: 0.012,
      resourceUnit: 'kWh',
      color: Color(0xFFE76F51),
      habitName: 'Save Electricity',
    ),
    EcoActivity(
      id: 'nature',
      name: 'Plant Care & Litter Patrol',
      subtitle: 'Gardening, Composting, Cleanup',
      icon: Icons.park,
      co2PerMin: 0.050,
      resourceName: 'Green Space Area',
      resourcePerMin: 1.2,
      resourceUnit: 'm²',
      color: Color(0xFF52B788),
      habitName: 'Nature & Plant Care',
    ),
  ];

  late EcoActivity _selectedActivity;
  Timer? _timer;
  int _seconds = 0;
  bool _isRunning = false;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _selectedActivity = activities.first;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
      lowerBound: 0.95,
      upperBound: 1.05,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  void _startTimer() {
    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _seconds++;
        });
      }
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    setState(() => _isRunning = false);
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _seconds = 0;
    });
  }

  double get _currentMinutes => _seconds / 60.0;
  double get _currentCo2Saved => _currentMinutes * _selectedActivity.co2PerMin;
  double get _currentResourceSaved => _currentMinutes * _selectedActivity.resourcePerMin;
  int get _earnedXp => (_seconds ~/ 15) + (_seconds >= 60 ? 10 : 0);

  String _formatTime(int totalSecs) {
    final m = (totalSecs ~/ 60).toString().padLeft(2, '0');
    final s = (totalSecs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _saveAndLogSession() async {
    if (_seconds < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Session must run at least 10 seconds to log impact.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _pauseTimer();
    final co2 = _currentCo2Saved;
    final resource = _currentResourceSaved;
    final xp = _earnedXp;
    final activity = _selectedActivity;
    final duration = _seconds;

    // Save session in database
    await DatabaseService.saveEcoSession(
      activityName: activity.name,
      durationSeconds: duration,
      co2Saved: co2,
      resourceSaved: resource,
      resourceUnit: activity.resourceUnit,
      xpEarned: xp,
    );

    // Also auto-complete or add the corresponding habit if present
    final habits = await DatabaseService.getAllHabits();
    final existingHabit = habits.firstWhere(
      (h) => h.name.toLowerCase().contains(activity.habitName.toLowerCase()) ||
          activity.habitName.toLowerCase().contains(h.name.toLowerCase()),
      orElse: () => Habit(
        id: const Uuid().v4(),
        name: activity.habitName,
        description: 'Live logged ${activity.name}',
        category: 'lifestyle',
        icon: 'eco_outlined',
        frequency: 'Daily',
        createdDate: DateTime.now(),
        environmentalImpactValue: co2 > 0 ? co2 : 1.0,
      ),
    );

    if (!habits.any((h) => h.id == existingHabit.id)) {
      await DatabaseService.addHabit(existingHabit);
    }
    await HabitService.completeHabitToday(existingHabit);

    final profile = await DatabaseService.getUserProfile();
    await AchievementService.checkAndUnlockAchievements(await DatabaseService.getAllHabits(), profile);

    if (mounted) {
      widget.onSessionSaved?.call();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF1B4332),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Color(0xFF52B788)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '🎉 Logged ${activity.name}!\n+${co2.toStringAsFixed(3)} kg CO₂ & +$xp XP awarded in real time.',
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF162019) : Colors.white;
    final cardBg = isDark ? const Color(0xFF223026) : const Color(0xFFF3F7F4);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle Bar
            Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 16),

            // Modal Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _selectedActivity.color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(_selectedActivity.icon, color: _selectedActivity.color, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'REAL-TIME ACTION TIMER',
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.0,
                            fontWeight: FontWeight.bold,
                            color: _primaryLight,
                          ),
                        ),
                        Text(
                          'Live Sustainability Stopwatch',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : _textDark,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Activity Selector Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: activities.map((act) {
                  final isSelected = act.id == _selectedActivity.id;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      selected: isSelected,
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(act.icon, size: 16, color: isSelected ? Colors.white : act.color),
                          const SizedBox(width: 6),
                          Text(act.name),
                        ],
                      ),
                      selectedColor: act.color,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : (isDark ? Colors.white70 : _textDark),
                      ),
                      onSelected: _isRunning
                          ? null
                          : (sel) {
                              if (sel) {
                                setState(() {
                                  _selectedActivity = act;
                                });
                              }
                            },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),

            // Digital Clock & Animated Pulsing Ring
            ScaleTransition(
              scale: _isRunning ? _pulseController : const AlwaysStoppedAnimation(1.0),
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: cardBg,
                  border: Border.all(
                    color: _isRunning ? _selectedActivity.color : Colors.grey.withValues(alpha: 0.2),
                    width: 4,
                  ),
                  boxShadow: _isRunning
                      ? [
                          BoxShadow(
                            color: _selectedActivity.color.withValues(alpha: 0.3),
                            blurRadius: 20,
                            spreadRadius: 2,
                          )
                        ]
                      : null,
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _formatTime(_seconds),
                        style: TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                          letterSpacing: 2.0,
                          color: isDark ? Colors.white : _textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _isRunning ? Colors.green : Colors.grey,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _isRunning ? 'TRACKING LIVE' : (_seconds > 0 ? 'PAUSED' : 'READY'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.8,
                              color: _isRunning ? Colors.green : _textLight,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Real-Time Dynamic Impact Counters
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _liveStatColumn(
                    label: 'CO₂ PREVENTED',
                    value: '${_currentCo2Saved.toStringAsFixed(3)} kg',
                    icon: Icons.cloud_done,
                    color: Colors.teal,
                  ),
                  Container(height: 36, width: 1, color: Colors.grey.withValues(alpha: 0.2)),
                  _liveStatColumn(
                    label: _selectedActivity.resourceName.toUpperCase(),
                    value: '${_currentResourceSaved.toStringAsFixed(1)} ${_selectedActivity.resourceUnit}',
                    icon: Icons.water_drop,
                    color: _selectedActivity.color,
                  ),
                  Container(height: 36, width: 1, color: Colors.grey.withValues(alpha: 0.2)),
                  _liveStatColumn(
                    label: 'REAL XP',
                    value: '+$_earnedXp XP',
                    icon: Icons.star,
                    color: Colors.amber[700]!,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Controls
            Row(
              children: [
                if (_seconds > 0) ...[
                  IconButton.filledTonal(
                    icon: const Icon(Icons.refresh),
                    tooltip: 'Reset Timer',
                    onPressed: _resetTimer,
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _isRunning ? _pauseTimer : _startTimer,
                    icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                    label: Text(
                      _isRunning ? 'Pause Timer' : (_seconds > 0 ? 'Resume Timer' : 'Start Live Action'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isRunning ? Colors.orange[800] : _selectedActivity.color,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                  ),
                ),
                if (_seconds >= 10) ...[
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _saveAndLogSession,
                    icon: const Icon(Icons.check),
                    label: const Text('Save & Log'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1B4332),
                      foregroundColor: const Color(0xFFD8F3DC),
                      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _liveStatColumn({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
                color: _textLight,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}

// ============================================================
// 2. REAL-TIME INTERACTIVE IMPACT CALCULATOR
// ============================================================

class EcoImpactCalculatorModal extends StatefulWidget {
  final VoidCallback? onImpactLogged;

  const EcoImpactCalculatorModal({super.key, this.onImpactLogged});

  static void show(BuildContext context, {VoidCallback? onImpactLogged}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => EcoImpactCalculatorModal(onImpactLogged: onImpactLogged),
    );
  }

  @override
  State<EcoImpactCalculatorModal> createState() => _EcoImpactCalculatorModalState();
}

class _EcoImpactCalculatorModalState extends State<EcoImpactCalculatorModal> {
  double _commuteKm = 5.0; // km cycled/walked instead of driving
  double _plantMeals = 1.0; // plant-based meals chosen
  double _plasticsAvoided = 3.0; // bottles / bags avoided
  double _showerMinsSaved = 4.0; // minutes shaved from shower
  double _energyHours = 2.0; // hours appliances turned off / LED

  // Scientific benchmarks (EPA & UNEP averages)
  double get _totalCo2Saved {
    return (_commuteKm * 0.21) +
        (_plantMeals * 1.50) +
        (_plasticsAvoided * 0.08) +
        (_showerMinsSaved * 0.04) +
        (_energyHours * 0.10);
  }

  double get _treeDaysEquivalent => _totalCo2Saved / 0.06; // 1 tree absorbs ~0.06 kg CO2/day
  double get _carMilesAvoided => _totalCo2Saved / 0.404; // 1 car mile produces ~0.404 kg CO2
  double get _waterSavedLitres => _showerMinsSaved * 9.5;
  double get _moneySavedEstimated => (_commuteKm * 0.18) + (_energyHours * 0.15); // fuel + electricity

  Future<void> _commitToTodayImpact() async {
    final co2 = _totalCo2Saved;
    await DatabaseService.addImpactToToday(co2);
    await DatabaseService.updateUserXP(15);

    if (mounted) {
      widget.onImpactLogged?.call();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF1B4332),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Text(
            '🌟 Committed +${co2.toStringAsFixed(2)} kg CO₂ and +15 XP directly to today\'s record!',
            style: const TextStyle(color: Colors.white),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF162019) : Colors.white;
    final cardBg = isDark ? const Color(0xFF223026) : const Color(0xFFF3F7F4);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.calculate_outlined, color: _primary, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DYNAMIC SCIENTIFIC TOOL',
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.0,
                            fontWeight: FontWeight.bold,
                            color: _primaryLight,
                          ),
                        ),
                        Text(
                          'Live Eco Impact Calculator',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : _textDark,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Live Dynamic Result Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1B4332), Color(0xFF2D6A4F)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: _primary.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Text(
                    'CALCULATED REAL-TIME SAVINGS',
                    style: TextStyle(
                      color: _accent,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_totalCo2Saved.toStringAsFixed(2)} kg CO₂',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _resultMini(
                        emoji: '🌲',
                        title: '${_treeDaysEquivalent.toStringAsFixed(1)} days',
                        subtitle: 'Tree Absorption',
                      ),
                      _resultMini(
                        emoji: '🚗',
                        title: '${_carMilesAvoided.toStringAsFixed(1)} mi',
                        subtitle: 'Car Travel Off',
                      ),
                      _resultMini(
                        emoji: '💧',
                        title: '${_waterSavedLitres.toStringAsFixed(0)} L',
                        subtitle: 'Water Preserved',
                      ),
                      _resultMini(
                        emoji: '💰',
                        title: '\$${_moneySavedEstimated.toStringAsFixed(2)}',
                        subtitle: 'Est. Money Saved',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Interactive Sliders
            _sliderCard(
              cardBg: cardBg,
              isDark: isDark,
              emoji: '🚲',
              title: 'Active Commute by Bike/Foot',
              value: '${_commuteKm.round()} km',
              current: _commuteKm,
              min: 0,
              max: 30,
              onChanged: (v) => setState(() => _commuteKm = v),
            ),
            const SizedBox(height: 12),
            _sliderCard(
              cardBg: cardBg,
              isDark: isDark,
              emoji: '🥗',
              title: 'Plant-Based Meals Chosen',
              value: '${_plantMeals.round()} meals',
              current: _plantMeals,
              min: 0,
              max: 6,
              onChanged: (v) => setState(() => _plantMeals = v),
            ),
            const SizedBox(height: 12),
            _sliderCard(
              cardBg: cardBg,
              isDark: isDark,
              emoji: '🥤',
              title: 'Single-Use Plastics Refused',
              value: '${_plasticsAvoided.round()} items',
              current: _plasticsAvoided,
              min: 0,
              max: 15,
              onChanged: (v) => setState(() => _plasticsAvoided = v),
            ),
            const SizedBox(height: 12),
            _sliderCard(
              cardBg: cardBg,
              isDark: isDark,
              emoji: '🚿',
              title: 'Shower Time Saved',
              value: '${_showerMinsSaved.round()} mins',
              current: _showerMinsSaved,
              min: 0,
              max: 15,
              onChanged: (v) => setState(() => _showerMinsSaved = v),
            ),
            const SizedBox(height: 12),
            _sliderCard(
              cardBg: cardBg,
              isDark: isDark,
              emoji: '💡',
              title: 'Appliances / Lights Unplugged',
              value: '${_energyHours.round()} hours',
              current: _energyHours,
              min: 0,
              max: 12,
              onChanged: (v) => setState(() => _energyHours = v),
            ),
            const SizedBox(height: 24),

            // Action Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _commitToTodayImpact,
                icon: const Icon(Icons.bookmark_add_outlined),
                label: const Text(
                  'Record to Today\'s Verified Impact',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _resultMini({required String emoji, required String title, required String subtitle}) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 2),
        Text(
          title,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
        ),
        Text(
          subtitle,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 9),
        ),
      ],
    );
  }

  Widget _sliderCard({
    required Color cardBg,
    required bool isDark,
    required String emoji,
    required String title,
    required String value,
    required double current,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.12)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : _textDark,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _primaryLight,
                  ),
                ),
              ),
            ],
          ),
          Slider(
            value: current,
            min: min,
            max: max,
            activeColor: _primary,
            inactiveColor: _primary.withValues(alpha: 0.2),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 3. REAL-TIME DAILY GREEN QUEST (Live Countdown to Midnight)
// ============================================================

class DailyQuestInfo {
  final String title;
  final String description;
  final String emoji;
  final String category;

  const DailyQuestInfo({
    required this.title,
    required this.description,
    required this.emoji,
    required this.category,
  });
}

class DailyGreenQuestCard extends StatefulWidget {
  final VoidCallback? onQuestCompleted;

  const DailyGreenQuestCard({super.key, this.onQuestCompleted});

  @override
  State<DailyGreenQuestCard> createState() => _DailyGreenQuestCardState();
}

class _DailyGreenQuestCardState extends State<DailyGreenQuestCard> {
  Timer? _countdownTimer;
  Duration _timeUntilMidnight = Duration.zero;
  bool _isCompleted = false;

  static const List<DailyQuestInfo> _weeklyQuests = [
    DailyQuestInfo(
      title: 'Meatless Monday Challenge',
      description: 'Choose 100% plant-based food for at least 1 full meal today.',
      emoji: '🥗',
      category: 'lifestyle',
    ),
    DailyQuestInfo(
      title: 'Turn-Off Tuesday',
      description: 'Unplug all unused chargers & electronics on standby mode.',
      emoji: '⚡',
      category: 'energy',
    ),
    DailyQuestInfo(
      title: 'Water Wednesday Blitz',
      description: 'Keep your shower strictly under 4 minutes with smart taps.',
      emoji: '💧',
      category: 'water',
    ),
    DailyQuestInfo(
      title: 'Transit Thursday Commute',
      description: 'Replace at least 1 car journey with walking, cycling, or transit.',
      emoji: '🚲',
      category: 'transport',
    ),
    DailyQuestInfo(
      title: 'Filter Friday Zero-Bottle',
      description: 'Use your reusable bottle exclusively and refuse plastic cups.',
      emoji: '🚰',
      category: 'recycling',
    ),
    DailyQuestInfo(
      title: 'Spruce Saturday Nature Care',
      description: 'Spend 15 active minutes watering plants, composting, or gardening.',
      emoji: '🌱',
      category: 'nature',
    ),
    DailyQuestInfo(
      title: 'Zero-Waste Sunday Cleanse',
      description: 'Avoid all disposable bags, utensils, and single-use packaging.',
      emoji: '🛍️',
      category: 'shopping',
    ),
  ];

  DailyQuestInfo get _todayQuest {
    final dayIndex = (DateTime.now().weekday - 1) % _weeklyQuests.length;
    return _weeklyQuests[dayIndex];
  }

  @override
  void initState() {
    super.initState();
    _checkCompletion();
    _startCountdown();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkCompletion() async {
    final completed = await DatabaseService.isQuestCompletedToday();
    if (mounted) setState(() => _isCompleted = completed);
  }

  void _startCountdown() {
    _updateRemaining();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) _updateRemaining();
    });
  }

  void _updateRemaining() {
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day + 1);
    setState(() {
      _timeUntilMidnight = midnight.difference(now);
    });
  }

  String _formatDuration(Duration d) {
    final h = d.inHours.toString().padLeft(2, '0');
    final m = (d.inMinutes % 60).toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '${h}h ${m}m ${s}s';
  }

  Future<void> _completeQuest() async {
    await DatabaseService.markQuestCompletedToday();
    setState(() => _isCompleted = true);
    widget.onQuestCompleted?.call();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF1B4332),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: const Row(
            children: [
              Icon(Icons.stars, color: Colors.amber),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  '🎉 Daily Quest Completed! +25 Bonus XP awarded in real time.',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final quest = _todayQuest;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                colors: [Color(0xFF1C2C22), Color(0xFF142018)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [Color(0xFFEBF7EE), Color(0xFFF4FAF5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _isCompleted ? Colors.green.withValues(alpha: 0.5) : _primaryLight.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'DAILY GREEN QUEST',
                      style: TextStyle(
                        color: _primary,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      '+25 XP',
                      style: TextStyle(
                        color: Colors.orange,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  const Icon(Icons.timer_outlined, size: 13, color: _textLight),
                  const SizedBox(width: 4),
                  Text(
                    _formatDuration(_timeUntilMidnight),
                    style: const TextStyle(
                      fontSize: 11,
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                      color: _textLight,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(quest.emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      quest.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : _textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      quest.description,
                      style: const TextStyle(fontSize: 12, color: _textLight),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (_isCompleted)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green, size: 16),
                      SizedBox(width: 4),
                      Text(
                        'Claimed',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ElevatedButton(
                  onPressed: _completeQuest,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    elevation: 0,
                  ),
                  child: const Text('Claim XP', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================
// 4. REAL-TIME DATA BACKUP & RESTORE HELPER (JSON)
// ============================================================

class DataBackupHelper {
  static Future<String> generateBackupJson() async {
    final habits = await DatabaseService.getAllHabits();
    final profile = await DatabaseService.getUserProfile();
    final settings = await DatabaseService.getSettings();
    final achievements = await DatabaseService.getAllAchievements();
    final dailyRecords = await DatabaseService.getDailyRecords();
    final ecoSessions = await DatabaseService.getEcoSessions();

    final map = {
      'app': 'GreenHabitTracker',
      'version': '2.0',
      'exported_at': DateTime.now().toIso8601String(),
      'profile': profile.toJson(),
      'settings': settings.toJson(),
      'habits': habits.map((h) => h.toJson()).toList(),
      'achievements': achievements.map((a) => a.toJson()).toList(),
      'daily_records': dailyRecords,
      'eco_sessions': ecoSessions,
    };

    return const JsonEncoder.withIndent('  ').convert(map);
  }

  static Future<bool> restoreFromJson(String jsonStr) async {
    try {
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
      if (decoded['app'] != 'GreenHabitTracker') return false;

      if (decoded['habits'] != null) {
        final List<dynamic> habitsList = decoded['habits'];
        final habits = habitsList.map((h) => Habit.fromJson(h as Map<String, dynamic>)).toList();
        await DatabaseService.saveHabits(habits);
      }

      if (decoded['profile'] != null) {
        final prof = UserProfile.fromJson(decoded['profile'] as Map<String, dynamic>);
        await DatabaseService.saveUserProfile(prof);
      }

      if (decoded['settings'] != null) {
        final st = AppSettings.fromJson(decoded['settings'] as Map<String, dynamic>);
        await DatabaseService.saveSettings(st);
      }

      return true;
    } catch (e) {
      debugPrint('Restore error: $e');
      return false;
    }
  }

  static void showExportDialog(BuildContext context) async {
    final jsonStr = await generateBackupJson();
    if (!context.mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.cloud_upload_outlined, color: _primary),
            SizedBox(width: 8),
            Text('Backup Data Export'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Here is your full real-time habit, impact, and profile data in JSON format:',
                style: TextStyle(fontSize: 13, color: _textLight),
              ),
              const SizedBox(height: 12),
              Container(
                height: 180,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    jsonStr,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 10),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: jsonStr));
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('✅ Full real-time JSON copied to clipboard!'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy to Clipboard'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  static void showImportDialog(BuildContext context, {VoidCallback? onRestored}) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.cloud_download_outlined, color: _primary),
            SizedBox(width: 8),
            Text('Restore From JSON'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Paste a valid Green Habit Tracker JSON backup to restore all data:',
              style: TextStyle(fontSize: 13, color: _textLight),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: 'Paste JSON here...',
                hintStyle: const TextStyle(fontSize: 12),
                filled: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              final success = await restoreFromJson(text);
              if (ctx.mounted) Navigator.pop(ctx);

              if (context.mounted) {
                if (success) {
                  onRestored?.call();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('🎉 Backup restored successfully in real time!'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('❌ Invalid JSON format. Restore failed.'),
                      backgroundColor: Colors.red,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Restore Data'),
          ),
        ],
      ),
    );
  }
}
