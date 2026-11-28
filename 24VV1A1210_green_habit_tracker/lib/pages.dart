import 'package:flutter/material.dart';
import 'models.dart';
import 'services.dart';

// Modern Eco Design Color Palette
const Color primary = Color(0xFF2D6A4F);
const Color primaryLight = Color(0xFF40916C);
const Color accent = Color(0xFFD8F3DC);
const Color accentDark = Color(0xFF1B4332);
const Color surface = Color(0xFFF7F9F6);
const Color surfaceDark = Color(0xFF121814);
const Color text = Color(0xFF1B2A22);
const Color textLight = Color(0xFF6B7E74);
const Color divider = Color(0xFFE2E8E2);

// Aliases for compatibility
const Color darkGreen = primary;
const Color mediumGreen = primaryLight;
const Color softGreen = accent;
const Color lightBackground = surface;
const Color mutedText = textLight;

// ============================================================
// HABIT DETAIL PAGE / CALENDAR VIEW
// ============================================================

class HabitDetailPage extends StatefulWidget {
  final Habit habit;

  const HabitDetailPage({super.key, required this.habit});

  @override
  State<HabitDetailPage> createState() => _HabitDetailPageState();
}

class _HabitDetailPageState extends State<HabitDetailPage> {
  late Habit currentHabit;
  late DateTime selectedMonth;

  @override
  void initState() {
    super.initState();
    currentHabit = widget.habit;
    selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  }

  Future<void> _toggleCompletion(DateTime date) async {
    final dateStr = _formatDate(date);
    final completionDates = List<String>.from(currentHabit.completionDates);
    final wasAdded = !completionDates.contains(dateStr);

    if (wasAdded) {
      completionDates.add(dateStr);
    } else {
      completionDates.remove(dateStr);
    }

    final updated = currentHabit.copyWith(
      completionDates: completionDates,
      currentStreak: HabitService.calculateCurrentStreak(
        currentHabit.copyWith(completionDates: completionDates),
      ),
      longestStreak: HabitService.calculateLongestStreak(
        currentHabit.copyWith(completionDates: completionDates),
      ),
    );

    await DatabaseService.updateHabit(updated);
    await DatabaseService.updateUserXP(wasAdded ? 10 : -10);
    final profile = await DatabaseService.getUserProfile();
    final allHabits = await DatabaseService.getAllHabits();
    await AchievementService.checkAndUnlockAchievements(allHabits, profile);

    if (mounted) {
      setState(() => currentHabit = updated);
    }
  }

  void _editHabit() {
    final nameController = TextEditingController(text: currentHabit.name);
    final descriptionController = TextEditingController(
      text: currentHabit.description,
    );
    String selectedCategory = currentHabit.category;
    String selectedFrequency = currentHabit.frequency;

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: Theme.of(context).cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          title: const Text(
            'Edit Habit',
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Habit Name',
                    filled: true,
                    fillColor: Theme.of(context).scaffoldBackgroundColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: divider),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: descriptionController,
                  decoration: InputDecoration(
                    labelText: 'Description',
                    filled: true,
                    fillColor: Theme.of(context).scaffoldBackgroundColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: divider),
                    ),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: selectedCategory,
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => selectedCategory = value);
                    }
                  },
                  items: HabitCategories.all
                      .map(
                        (cat) => DropdownMenuItem(
                          value: cat.id,
                          child: Text('${cat.emoji} ${cat.name}'),
                        ),
                      )
                      .toList(),
                  decoration: InputDecoration(
                    labelText: 'Category',
                    filled: true,
                    fillColor: Theme.of(context).scaffoldBackgroundColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: divider),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: selectedFrequency,
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => selectedFrequency = value);
                    }
                  },
                  items: ['Daily', 'Weekdays', 'Weekends']
                      .map(
                        (freq) => DropdownMenuItem(
                          value: freq,
                          child: Text(freq),
                        ),
                      )
                      .toList(),
                  decoration: InputDecoration(
                    labelText: 'Frequency',
                    filled: true,
                    fillColor: Theme.of(context).scaffoldBackgroundColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: divider),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel', style: TextStyle(color: textLight)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
              ),
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) return;

                final updated = currentHabit.copyWith(
                  name: name,
                  description: descriptionController.text.trim(),
                  category: selectedCategory,
                  frequency: selectedFrequency,
                );

                final nav = Navigator.of(dialogCtx);
                final messenger = ScaffoldMessenger.of(context);

                await DatabaseService.updateHabit(updated);
                if (!mounted) return;

                nav.pop();
                setState(() => currentHabit = updated);
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('✨ Habit updated successfully'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'nature':
        return Icons.eco_outlined;
      case 'recycling':
        return Icons.recycling_outlined;
      case 'water':
        return Icons.water_drop_outlined;
      case 'energy':
        return Icons.lightbulb_outline;
      case 'transport':
        return Icons.directions_bike_outlined;
      case 'shopping':
        return Icons.shopping_bag_outlined;
      default:
        return Icons.favorite_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(
      selectedMonth.year,
      selectedMonth.month + 1,
      0,
    ).day;
    final firstDayOfMonth = DateTime(
      selectedMonth.year,
      selectedMonth.month,
      1,
    );
    final startingDayOffset = firstDayOfMonth.weekday - 1;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E2A22) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF2C3E33) : const Color(0xFFE5EDE4);
    final headingColor = isDark ? Colors.white : darkGreen;

    final impactKg = (currentHabit.completionCount * currentHabit.environmentalImpactValue).toStringAsFixed(1);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          Navigator.pop(context, currentHabit);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Habit Details', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context, currentHabit),
          ),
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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFF1B4332), const Color(0xFF2D6A4F)]
                        : [const Color(0xFF2D6A4F), const Color(0xFF40916C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.2),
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
                            _getCategoryIcon(currentHabit.category),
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
                                currentHabit.name,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${currentHabit.category.toUpperCase()} • ${currentHabit.frequency}',
                                style: TextStyle(
                                  fontSize: 12,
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
                    if (currentHabit.description.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        currentHabit.description,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.9),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Quick Stats Row
              Row(
                children: [
                  _statBox(
                    emoji: '🔥',
                    value: '${currentHabit.currentStreak}',
                    label: 'Current Streak',
                    cardBg: cardBg,
                    cardBorder: cardBorder,
                    textColor: headingColor,
                  ),
                  const SizedBox(width: 10),
                  _statBox(
                    emoji: '🏆',
                    value: '${currentHabit.longestStreak}',
                    label: 'Best Streak',
                    cardBg: cardBg,
                    cardBorder: cardBorder,
                    textColor: headingColor,
                  ),
                  const SizedBox(width: 10),
                  _statBox(
                    emoji: '🌱',
                    value: '$impactKg kg',
                    label: 'CO₂ Saved',
                    cardBg: cardBg,
                    cardBorder: cardBorder,
                    textColor: headingColor,
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Calendar Header & Navigator
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Activity History',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: headingColor,
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: cardBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left, size: 20),
                          onPressed: () {
                            setState(() {
                              selectedMonth = DateTime(
                                selectedMonth.year,
                                selectedMonth.month - 1,
                              );
                            });
                          },
                          visualDensity: VisualDensity.compact,
                        ),
                        Text(
                          '${_monthName(selectedMonth.month)} ${selectedMonth.year}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: headingColor,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.chevron_right, size: 20),
                          onPressed: () {
                            setState(() {
                              selectedMonth = DateTime(
                                selectedMonth.year,
                                selectedMonth.month + 1,
                              );
                            });
                          },
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Calendar Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Weekday headers
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                          .map(
                            (day) => SizedBox(
                              width: 34,
                              child: Center(
                                child: Text(
                                  day,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: textLight.withValues(alpha: 0.8),
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1, color: divider),
                    const SizedBox(height: 12),
                    // Grid of Days
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                      ),
                      itemCount: 35,
                      itemBuilder: (context, index) {
                        final dayNumber = index - startingDayOffset + 1;
                        final isInMonth = dayNumber > 0 && dayNumber <= daysInMonth;

                        if (!isInMonth) {
                          return const SizedBox();
                        }

                        final date = DateTime(
                          selectedMonth.year,
                          selectedMonth.month,
                          dayNumber,
                        );
                        final isCompleted = currentHabit.isCompletedOn(date);
                        final now = DateTime.now();
                        final isToday = now.year == date.year &&
                            now.month == date.month &&
                            now.day == date.day;
                        final isFuture = date.isAfter(DateTime(now.year, now.month, now.day));

                        return GestureDetector(
                          onTap: isFuture ? null : () => _toggleCompletion(date),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              color: isCompleted
                                  ? primary
                                  : (isToday
                                      ? (isDark ? const Color(0xFF244434) : accent)
                                      : (isDark ? const Color(0xFF18221B) : const Color(0xFFF3F7F2))),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isToday
                                    ? primary
                                    : (isCompleted ? primary : cardBorder),
                                width: isToday ? 1.5 : 1,
                              ),
                            ),
                            child: Center(
                              child: isCompleted
                                  ? const Icon(
                                      Icons.check,
                                      size: 16,
                                      color: Colors.white,
                                    )
                                  : Text(
                                      dayNumber.toString(),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                                        color: isFuture
                                            ? textLight.withValues(alpha: 0.3)
                                            : (isToday ? primary : (isDark ? Colors.white70 : text)),
                                      ),
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    // Legend
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _legendItem(color: primary, label: 'Completed'),
                        const SizedBox(width: 16),
                        _legendItem(color: isDark ? const Color(0xFF244434) : accent, label: 'Today', hasBorder: true),
                        const SizedBox(width: 16),
                        _legendItem(color: isDark ? const Color(0xFF18221B) : const Color(0xFFF3F7F2), label: 'Not tracked'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Tip Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF192C21) : const Color(0xFFEBF7EE),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: primary.withValues(alpha: 0.2)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lightbulb_outline, color: primary, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tap any previous day to log or edit your past activity for this habit.',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? Colors.white70 : text,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

  Widget _legendItem({required Color color, required String label, bool hasBorder = false}) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
            border: hasBorder ? Border.all(color: primary, width: 1) : null,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: textLight),
        ),
      ],
    );
  }

  Widget _statBox({
    required String emoji,
    required String value,
    required String label,
    required Color cardBg,
    required Color cardBorder,
    required Color textColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cardBorder),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, color: textLight),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _monthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }
}
