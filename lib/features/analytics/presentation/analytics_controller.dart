import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../../habits/data/habit_repository.dart';

final weeklyConsistencyProvider = FutureProvider<List<double>>((ref) async {
  final repo = ref.watch(habitRepositoryProvider);
  return repo.getCompletionRatesForLastDays(7);
});
