import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../habits/data/habit_repository.dart';
import '../../prayers/data/prayer_repository.dart';

enum AnalyticsTimeRange { week, month }

final analyticsTimeRangeProvider = StateProvider<AnalyticsTimeRange>((ref) => AnalyticsTimeRange.week);

final habitConsistencyProvider = FutureProvider.family<List<double>, int>((ref, offset) async {
  final repo = ref.watch(habitRepositoryProvider);
  final timeRange = ref.watch(analyticsTimeRangeProvider);
  
  DateTime endDate;
  int days;
  
  if (timeRange == AnalyticsTimeRange.week) {
    days = 7;
    final now = DateTime.now();
    // Calculate the Sunday of the current week (weekday 7)
    final currentSunday = now.add(Duration(days: 7 - now.weekday));
    endDate = currentSunday.subtract(Duration(days: offset * days));
  } else {
    final now = DateTime.now();
    final targetMonth = DateTime(now.year, now.month - offset, 1);
    final nextMonth = DateTime(targetMonth.year, targetMonth.month + 1, 1);
    endDate = nextMonth.subtract(const Duration(days: 1));
    days = endDate.day;
  }
  
  return repo.getCompletionRatesForLastDays(days, endDate: endDate);
});

final prayerConsistencyProvider = FutureProvider.family<List<double>, int>((ref, offset) async {
  final repo = ref.watch(prayerRepositoryProvider);
  final timeRange = ref.watch(analyticsTimeRangeProvider);
  
  DateTime endDate;
  int days;
  
  if (timeRange == AnalyticsTimeRange.week) {
    days = 7;
    final now = DateTime.now();
    final currentSunday = now.add(Duration(days: 7 - now.weekday));
    endDate = currentSunday.subtract(Duration(days: offset * days));
  } else {
    final now = DateTime.now();
    final targetMonth = DateTime(now.year, now.month - offset, 1);
    final nextMonth = DateTime(targetMonth.year, targetMonth.month + 1, 1);
    endDate = nextMonth.subtract(const Duration(days: 1));
    days = endDate.day;
  }
  
  return repo.getCompletionRatesForLastDays(days, endDate: endDate);
});
