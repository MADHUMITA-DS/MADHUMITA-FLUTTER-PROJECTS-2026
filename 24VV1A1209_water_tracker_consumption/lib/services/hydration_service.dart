import '../models/user_profile.dart';
import '../models/user_settings.dart';
import '../models/water_intake.dart';
import '../repositories/water_repository.dart';

class HydrationService {
  final WaterRepository _waterRepository = WaterRepository();

  Future<Map<String, dynamic>> getDashboardSnapshot(
    int userId,
    UserProfile user,
    UserSettings settings,
  ) async {
    final today = DateTime.now();
    final todayTotal = await _waterRepository.getTotalForDate(userId, today);
    final remaining = (settings.dailyGoalMl - todayTotal).clamp(
      0,
      settings.dailyGoalMl,
    );
    final percentage = settings.dailyGoalMl == 0
        ? 0.0
        : (todayTotal / settings.dailyGoalMl * 100).clamp(0.0, 100.0);
    final currentStreak = await getCurrentStreak(userId, settings.dailyGoalMl);
    final longestStreak = await getLongestStreak(userId, settings.dailyGoalMl);
    final todayDrinks = (await _waterRepository.getForDate(
      userId,
      today,
    )).length;

    return {
      'todayTotal': todayTotal,
      'goal': settings.dailyGoalMl,
      'remaining': remaining,
      'percentage': percentage,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'dayDrinks': todayDrinks,
      'suggestion': getSmartSuggestion(todayTotal, settings.dailyGoalMl),
      'goalReached': todayTotal >= settings.dailyGoalMl,
    };
  }

  Future<int> getCurrentStreak(int userId, int dailyGoalMl) async {
    final entries = await _waterRepository.getAllForUser(userId);
    if (entries.isEmpty) return 0;
    final totals = <DateTime, int>{};
    for (final entry in entries) {
      final day = DateTime(
        entry.consumedAt.year,
        entry.consumedAt.month,
        entry.consumedAt.day,
      );
      totals[day] = (totals[day] ?? 0) + entry.amountMl;
    }

    int streak = 0;
    DateTime cursor = DateTime.now();
    while (true) {
      final day = DateTime(cursor.year, cursor.month, cursor.day);
      final total = totals[day] ?? 0;
      if (total >= dailyGoalMl) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  Future<int> getLongestStreak(int userId, int dailyGoalMl) async {
    final entries = await _waterRepository.getAllForUser(userId);
    if (entries.isEmpty) return 0;

    final totals = <DateTime, int>{};
    for (final entry in entries) {
      final day = DateTime(
        entry.consumedAt.year,
        entry.consumedAt.month,
        entry.consumedAt.day,
      );
      totals[day] = (totals[day] ?? 0) + entry.amountMl;
    }

    final sortedDates = totals.keys.toList()..sort();
    if (sortedDates.isEmpty) return 0;

    int longest = 0;
    int current = 0;
    DateTime? previous;

    for (final date in sortedDates) {
      final dayTotal = totals[date] ?? 0;
      final previousDate = previous;
      if (previousDate != null && date.difference(previousDate).inDays == 1) {
        if (dayTotal >= dailyGoalMl) {
          current++;
          longest = longest < current ? current : longest;
        } else {
          current = 0;
        }
      } else {
        current = dayTotal >= dailyGoalMl ? 1 : 0;
      }
      previous = date;
    }

    return longest;
  }

  String getSmartSuggestion(int todayTotal, int goal) {
    final remaining = goal - todayTotal;
    if (remaining <= 0) {
      return 'Daily goal completed. Great work.';
    }
    if (remaining >= goal * 0.75) {
      return 'You are well on your way. Keep sipping throughout the day.';
    }
    if (remaining >= goal * 0.5) {
      return 'You are halfway there — a few glasses will finish the goal.';
    }
    return 'You are $remaining ml away from today\'s target.';
  }

  List<WaterIntake> sortHistory(List<WaterIntake> items) {
    final sorted = List<WaterIntake>.from(items);
    sorted.sort((a, b) => b.consumedAt.compareTo(a.consumedAt));
    return sorted;
  }

  Map<String, List<WaterIntake>> groupHistoryByDay(List<WaterIntake> items) {
    final grouped = <String, List<WaterIntake>>{};
    for (final item in items) {
      final key =
          '${item.consumedAt.year}-${item.consumedAt.month.toString().padLeft(2, '0')}-${item.consumedAt.day.toString().padLeft(2, '0')}';
      grouped.putIfAbsent(key, () => <WaterIntake>[]).add(item);
    }
    return grouped;
  }
}
