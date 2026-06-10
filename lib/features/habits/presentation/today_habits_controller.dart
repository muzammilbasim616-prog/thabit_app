import 'dart:async';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../data/habit_repository.dart';
import '../domain/habit.dart';
import '../../prayers/presentation/today_controller.dart'; // To share selectedDateProvider
import '../../analytics/presentation/analytics_controller.dart';

final todayHabitsProvider = AsyncNotifierProvider<TodayHabitsController, List<DailyHabitRecord>>(() {
  return TodayHabitsController();
});

class TodayHabitsController extends AsyncNotifier<List<DailyHabitRecord>> {
  @override
  FutureOr<List<DailyHabitRecord>> build() async {
    final date = ref.watch(selectedDateProvider);
    final repository = ref.watch(habitRepositoryProvider);
    return repository.getRecordsForDate(date);
  }

  Future<void> toggleCompletion(DailyHabitRecord record) async {
    final repository = ref.watch(habitRepositoryProvider);
    await repository.toggleHabitCompletion(record);
    ref.invalidateSelf();
    ref.invalidate(habitConsistencyProvider);
  }

  Future<void> toggleSkipped(DailyHabitRecord record) async {
    final repository = ref.watch(habitRepositoryProvider);
    await repository.toggleHabitSkipped(record);
    ref.invalidateSelf();
    ref.invalidate(habitConsistencyProvider);
  }
}

// A provider to fetch the habit details (title, icon) for a given ID
final habitDetailsProvider = FutureProvider.family<Habit?, int>((ref, habitId) async {
  final repository = ref.watch(habitRepositoryProvider);
  final allHabits = await repository.getAllHabits();
  return allHabits.where((h) => h.id == habitId).firstOrNull;
});
