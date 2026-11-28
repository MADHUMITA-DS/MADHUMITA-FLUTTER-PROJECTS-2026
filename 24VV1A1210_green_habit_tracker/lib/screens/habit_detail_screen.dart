import 'package:flutter/material.dart';
import '../models/models.dart';
import '../repositories/habit_repository.dart';
import '../theme/app_colors.dart';
import 'add_edit_habit_screen.dart';

/// Detailed view of a habit with interactive activity calendar, streak stats, and history
class HabitDetailPage extends StatefulWidget {
  final Habit habit;

  const HabitDetailPage({super.key, required this.habit});

  @override
  State<HabitDetailPage> createState() => _HabitDetailPageState();
}

class _HabitDetailPageState extends State<HabitDetailPage> {
  final HabitRepository _habitRepo = HabitRepository();
  late Habit _currentHabit;
  late DateTime _selectedMonth;

  @override
  void initState() {
    super.initState();
    _currentHabit = widget.habit;
    _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  }

  Future<void> _toggleCompletion(DateTime date) async {
    final updated = await _habitRepo.toggleCompletion(
      habitId: _currentHabit.id,
      userId: _currentHabit.userId,
      date: date,
    );
    if (mounted) {
      setState(() => _currentHabit = updated);
    }
  }

  Future<void> _editHabit() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddEditHabitScreen(
          userId: _currentHabit.userId,
          habitToEdit: _currentHabit,
        ),
      ),
    );

    if (updated == true) {
      final refreshed = await _habitRepo.getHabitById(_currentHabit.id);
      if (refreshed != null && mounted) {
        setState(() => _currentHabit = refreshed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final categoryMeta = HabitCategories.byId(_currentHabit.category);
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final cardBorder = isDark ? AppColors.borderDark : AppColors.borderLight;

    final daysInMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;
    final firstDayOfMonth = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    final startingDayOffset = firstDayOfMonth.weekday - 1;

    final totalCO2 = (_currentHabit.completionCount * _currentHabit.environmentalImpactValue).toStringAsFixed(1);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Habit Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Habit',
            onPressed: _editHabit,
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero Summary Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF1B3828), const Color(0xFF11251A)]
                        : [AppColors.forestEmerald, AppColors.forestDeep],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.forestEmerald.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            HabitCategories.getIconData(_currentHabit.icon),
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _currentHabit.name,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${categoryMeta.name.toUpperCase()} • ${_currentHabit.frequency}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.8),
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (_currentHabit.description.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        _currentHabit.description,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.85),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Streak & Impact Stats Row
              Row(
                children: [
                  _statTile('🔥', '${_currentHabit.currentStreak}', 'Current Streak', cardBg, cardBorder, isDark),
                  const SizedBox(width: 8),
                  _statTile('🏆', '${_currentHabit.longestStreak}', 'Best Streak', cardBg, cardBorder, isDark),
                  const SizedBox(width: 8),
                  _statTile('🌱', '$totalCO2 kg', 'CO₂ Saved', cardBg, cardBorder, isDark),
                  const SizedBox(width: 8),
                  _statTile('✅', '${_currentHabit.completionCount}', 'Completed', cardBg, cardBorder, isDark),
                ],
              ),
              const SizedBox(height: 22),

              // Calendar Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Activity History',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : AppColors.forestDeep,
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: cardBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left, size: 20),
                          onPressed: () {
                            setState(() {
                              _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
                            });
                          },
                          visualDensity: VisualDensity.compact,
                        ),
                        Text(
                          '${_monthName(_selectedMonth.month)} ${_selectedMonth.year}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right, size: 20),
                          onPressed: () {
                            setState(() {
                              _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
                            });
                          },
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Calendar Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Weekday initials
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                          .map(
                            (day) => SizedBox(
                              width: 32,
                              child: Center(
                                child: Text(
                                  day,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? Colors.white38 : AppColors.textMutedLight,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 8),
                    Divider(height: 1, color: cardBorder),
                    const SizedBox(height: 10),

                    // Grid of Days
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                      ),
                      itemCount: 35,
                      itemBuilder: (context, index) {
                        final dayNumber = index - startingDayOffset + 1;
                        final isInMonth = dayNumber > 0 && dayNumber <= daysInMonth;

                        if (!isInMonth) return const SizedBox();

                        final date = DateTime(_selectedMonth.year, _selectedMonth.month, dayNumber);
                        final isCompleted = _currentHabit.isCompletedOn(date);
                        final now = DateTime.now();
                        final isToday = now.year == date.year && now.month == date.month && now.day == date.day;
                        final isFuture = date.isAfter(DateTime(now.year, now.month, now.day));

                        return GestureDetector(
                          onTap: isFuture ? null : () => _toggleCompletion(date),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              color: isCompleted
                                  ? AppColors.forestEmerald
                                  : (isToday
                                      ? (isDark ? const Color(0xFF233A2C) : AppColors.mintLight)
                                      : (isDark ? const Color(0xFF1B2820) : const Color(0xFFF3F7F4))),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isToday ? AppColors.forestEmerald : (isCompleted ? AppColors.forestEmerald : cardBorder),
                                width: isToday ? 1.5 : 1,
                              ),
                            ),
                            child: Center(
                              child: isCompleted
                                  ? const Icon(Icons.check, size: 16, color: Colors.white)
                                  : Text(
                                      '$dayNumber',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                                        color: isFuture
                                            ? (isDark ? Colors.white24 : Colors.black26)
                                            : (isToday ? AppColors.forestEmerald : (isDark ? Colors.white70 : AppColors.textPrimaryLight)),
                                      ),
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),

                    // Legend
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _legendDot(AppColors.forestEmerald, 'Completed'),
                        const SizedBox(width: 14),
                        _legendDot(isDark ? const Color(0xFF233A2C) : AppColors.mintLight, 'Today', border: true),
                        const SizedBox(width: 14),
                        _legendDot(isDark ? const Color(0xFF1B2820) : const Color(0xFFF3F7F4), 'Pending'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statTile(String emoji, String value, String label, Color bg, Color border, bool isDark) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : AppColors.forestDeep,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                color: isDark ? AppColors.textMutedDark : AppColors.textSecondaryLight,
              ),
              maxLines: 1,
            ),
          ],
        ),
      ),
    );
  }

  Widget _legendDot(Color color, String label, {bool border = false}) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: border ? Border.all(color: AppColors.forestEmerald) : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  String _monthName(int m) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[m - 1];
  }
}
