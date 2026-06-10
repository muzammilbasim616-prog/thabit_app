import 'dart:async';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:isar/isar.dart';

import '../data/prayer_repository.dart';
import '../domain/prayer_record.dart';
import '../../analytics/presentation/analytics_controller.dart';

final selectedDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

final todayPrayersProvider = AsyncNotifierProvider<TodayPrayersController, List<PrayerRecord>>(() {
  return TodayPrayersController();
});

class TodayPrayersController extends AsyncNotifier<List<PrayerRecord>> {
  @override
  FutureOr<List<PrayerRecord>> build() async {
    final date = ref.watch(selectedDateProvider);
    final repository = ref.watch(prayerRepositoryProvider);
    return repository.getPrayersForDate(date);
  }

  Future<void> updateStatus(Id id, PrayerStatus status) async {
    final repository = ref.watch(prayerRepositoryProvider);
    await repository.updatePrayerStatus(id, status);
    
    // Refresh the state
    ref.invalidateSelf();
    ref.invalidate(prayerConsistencyProvider);
  }
}
