import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:isar/isar.dart';

import '../../../core/database/database_provider.dart';
import '../domain/habit.dart';

final habitRepositoryProvider = Provider<HabitRepository>((ref) {
  final isar = ref.watch(databaseProvider);
  return HabitRepository(isar);
});

class HabitRepository {
  final Isar _isar;

  HabitRepository(this._isar);

  /// Get all active habits
  Future<List<Habit>> getAllHabits() async {
    return await _isar.habits.where().findAll();
  }

  /// Create a new habit
  Future<void> createHabit(Habit habit) async {
    await _isar.writeTxn(() async {
      await _isar.habits.put(habit);
    });
  }

  /// Delete a habit and its records
  Future<void> deleteHabit(Id habitId) async {
    await _isar.writeTxn(() async {
      await _isar.habits.delete(habitId);
      await _isar.dailyHabitRecords
          .filter()
          .habitIdEqualTo(habitId)
          .deleteAll();
    });
  }

  /// Get daily habit records for a specific date
  Future<List<DailyHabitRecord>> getRecordsForDate(DateTime date) async {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    
    // First, fetch all active habits
    final habits = await getAllHabits();
    
    // Then fetch existing records for this date
    final existingRecords = await _isar.dailyHabitRecords
        .filter()
        .dateEqualTo(normalizedDate)
        .findAll();

    // If records are missing for any habit, create them in memory
    // (We only save them to the DB when their state actually changes to avoid bloating)
    final allRecords = <DailyHabitRecord>[];
    
    for (final habit in habits) {
      final existing = existingRecords.where((r) => r.habitId == habit.id).firstOrNull;
      if (existing != null) {
        allRecords.add(existing);
      } else {
        allRecords.add(DailyHabitRecord()
          ..date = normalizedDate
          ..habitId = habit.id
          ..isCompleted = false
          ..isSkipped = false
        );
      }
    }

    return allRecords;
  }

  /// Toggle completion status of a habit for a specific date
  Future<void> toggleHabitCompletion(DailyHabitRecord record) async {
    await _isar.writeTxn(() async {
      record.isCompleted = !record.isCompleted;
      if (record.isCompleted) record.isSkipped = false;
      await _isar.dailyHabitRecords.put(record);
    });
  }
  
  /// Mark a habit as skipped for a specific date
  Future<void> toggleHabitSkipped(DailyHabitRecord record) async {
    await _isar.writeTxn(() async {
      record.isSkipped = !record.isSkipped;
      if (record.isSkipped) record.isCompleted = false;
      await _isar.dailyHabitRecords.put(record);
    });
  }

  /// Get completion rate for the last [days] days ending on [endDate] (defaults to today)
  Future<List<double>> getCompletionRatesForLastDays(int days, {DateTime? endDate}) async {
    final end = endDate ?? DateTime.now();
    final rates = <double>[];
    
    // Fetch all habits to check their creation dates
    final allHabits = await _isar.habits.where().findAll();

    final today = DateTime.now();
    final normalizedToday = DateTime(today.year, today.month, today.day);

    for (int i = days - 1; i >= 0; i--) {
      final date = DateTime(end.year, end.month, end.day).subtract(Duration(days: i));
      
      if (date.isAfter(normalizedToday)) {
        rates.add(-1.0);
        continue;
      }
      
      // Only count habits that were created on or before this date
      final activeHabitsCount = allHabits.where((h) {
        final createdDate = DateTime(h.createdAt.year, h.createdAt.month, h.createdAt.day);
        return createdDate.isBefore(date) || createdDate.isAtSameMomentAs(date);
      }).length;

      if (activeHabitsCount == 0) {
        rates.add(-1.0);
        continue;
      }

      final completedRecordsCount = await _isar.dailyHabitRecords
          .filter()
          .dateEqualTo(date)
          .and()
          .isCompletedEqualTo(true)
          .count();

      double rate = (completedRecordsCount / activeHabitsCount) * 100;
      if (rate > 100.0) rate = 100.0;
      rates.add(rate);
    }

    return rates;
  }
}
