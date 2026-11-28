import 'dart:async';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../repositories/stats_repository.dart';
import '../theme/app_colors.dart';

/// Live Eco Action Timer Modal with real-time carbon reduction stopwatch
class LiveTimerModal extends StatefulWidget {
  final String userId;
  final VoidCallback? onSessionSaved;

  const LiveTimerModal({
    super.key,
    required this.userId,
    this.onSessionSaved,
  });

  static void show(BuildContext context, {required String userId, VoidCallback? onSessionSaved}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => LiveTimerModal(userId: userId, onSessionSaved: onSessionSaved),
    );
  }

  @override
  State<LiveTimerModal> createState() => _LiveTimerModalState();
}

class _LiveTimerModalState extends State<LiveTimerModal> {
  final StatsRepository _statsRepo = StatsRepository();

  int _selectedActivityIndex = 0;
  Timer? _timer;
  int _secondsElapsed = 0;
  bool _isRunning = false;

  final List<Map<String, dynamic>> _activities = [
    {
      'name': 'Zero-Emission Commute',
      'subtitle': 'Walk, Run, or Cycle',
      'icon': Icons.directions_bike,
      'color': Color(0xFF2D6A4F),
      'co2PerMin': 0.035, // ~2.1 kg/hr
      'resourceName': 'Energy Burned',
      'resourcePerMin': 7.5,
      'resourceUnit': 'kcal',
      'xpPerMin': 2,
    },
    {
      'name': 'Quick Eco Shower',
      'subtitle': 'Save Heated Water (< 5 min)',
      'icon': Icons.shower,
      'color': Color(0xFF0077B6),
      'co2PerMin': 0.040,
      'resourceName': 'Water Conserved',
      'resourcePerMin': 9.5,
      'resourceUnit': 'Liters',
      'xpPerMin': 3,
    },
    {
      'name': 'Digital Detox / Standby Power',
      'subtitle': 'Screen-Free Electricity Save',
      'icon': Icons.power_off,
      'color': Color(0xFFE76F51),
      'co2PerMin': 0.010,
      'resourceName': 'Power Saved',
      'resourcePerMin': 0.015,
      'resourceUnit': 'kWh',
      'xpPerMin': 1,
    },
  ];

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _secondsElapsed++);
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
      _secondsElapsed = 0;
    });
  }

  Future<void> _saveSession() async {
    if (_secondsElapsed < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Activity too short to record. Keep going!')),
      );
      return;
    }

    final activity = _activities[_selectedActivityIndex];
    final minutes = _secondsElapsed / 60.0;
    final co2 = double.parse((minutes * (activity['co2PerMin'] as double)).toStringAsFixed(3));
    final resource = double.parse((minutes * (activity['resourcePerMin'] as double)).toStringAsFixed(1));
    final xp = (minutes * (activity['xpPerMin'] as int)).ceil().clamp(5, 100);

    final session = EcoSession(
      userId: widget.userId,
      activityName: activity['name'] as String,
      durationSeconds: _secondsElapsed,
      co2Saved: co2,
      resourceSaved: resource,
      resourceUnit: activity['resourceUnit'] as String,
      xpEarned: xp,
      createdAt: DateTime.now(),
    );

    await _statsRepo.saveEcoSession(session);

    if (!mounted) return;
    Navigator.pop(context);
    widget.onSessionSaved?.call();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.forestEmerald,
        content: Text('🎉 Saved! Earned +$xp XP and offset $co2 kg CO₂!'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatTime(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activity = _activities[_selectedActivityIndex];
    final activityColor = activity['color'] as Color;

    final minutes = _secondsElapsed / 60.0;
    final currentCO2 = (minutes * (activity['co2PerMin'] as double)).toStringAsFixed(3);
    final currentResource = (minutes * (activity['resourcePerMin'] as double)).toStringAsFixed(1);
    final currentXP = (minutes * (activity['xpPerMin'] as int)).ceil();

    return Container(
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 30,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.black12,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Live Eco Action Stopwatch',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.forestDeep,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Activity Selector Pills
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _activities.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final act = _activities[i];
                final isSelected = _selectedActivityIndex == i;
                final col = act['color'] as Color;

                return GestureDetector(
                  onTap: _isRunning
                      ? null
                      : () => setState(() {
                            _selectedActivityIndex = i;
                            _secondsElapsed = 0;
                          }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? col
                          : (isDark ? const Color(0xFF1F2F25) : const Color(0xFFEFF5F0)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          act['icon'] as IconData,
                          size: 16,
                          color: isSelected ? Colors.white : col,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          act['name'] as String,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSelected ? Colors.white : (isDark ? Colors.white70 : AppColors.textPrimaryLight),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          // Stopwatch Display
          Container(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 32),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: activityColor.withValues(alpha: isDark ? 0.15 : 0.08),
              border: Border.all(color: activityColor.withValues(alpha: 0.3), width: 3),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatTime(_secondsElapsed),
                  style: TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.0,
                    color: isDark ? Colors.white : AppColors.forestDeep,
                  ),
                ),
                Text(
                  _isRunning ? 'RECORDING IMPACT' : (_secondsElapsed > 0 ? 'PAUSED' : 'READY'),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: activityColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Live Metrics Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _metricPill('🌱 CO₂ Saved', '$currentCO2 kg', isDark),
              _metricPill(activity['resourceName'] as String, '$currentResource ${activity['resourceUnit']}', isDark),
              _metricPill('⭐ XP Earned', '+$currentXP XP', isDark),
            ],
          ),
          const SizedBox(height: 24),

          // Controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_secondsElapsed > 0) ...[
                OutlinedButton(
                  onPressed: _resetTimer,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Reset'),
                ),
                const SizedBox(width: 12),
              ],
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isRunning ? AppColors.flame : activityColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _isRunning ? _pauseTimer : _startTimer,
                icon: Icon(_isRunning ? Icons.pause : Icons.play_arrow),
                label: Text(
                  _isRunning ? 'Pause' : (_secondsElapsed > 0 ? 'Resume' : 'Start Timer'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
              if (_secondsElapsed > 0) ...[
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.forestEmerald,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _saveSession,
                  icon: const Icon(Icons.check),
                  label: const Text('Save', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricPill(String title, String value, bool isDark) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : AppColors.forestDeep,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: TextStyle(
            fontSize: 10,
            color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
          ),
        ),
      ],
    );
  }
}
