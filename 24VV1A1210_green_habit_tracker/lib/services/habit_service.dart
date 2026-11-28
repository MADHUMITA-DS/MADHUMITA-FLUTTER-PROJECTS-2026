import '../models/models.dart';
import '../repositories/habit_repository.dart';

/// Habit Service providing high-level business logic
class HabitService {
  static int calculateCurrentStreak(Habit habit) {
    return HabitRepository.calculateCurrentStreak(habit.completionDates);
  }

  static int calculateLongestStreak(Habit habit) {
    return HabitRepository.calculateLongestStreak(habit.completionDates);
  }
}
