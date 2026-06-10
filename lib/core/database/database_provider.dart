import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

import '../../features/habits/domain/habit.dart';
import '../../features/prayers/domain/prayer_record.dart';
import '../../features/settings/domain/notification_settings.dart';

final databaseProvider = Provider<Isar>((ref) {
  throw UnimplementedError('databaseProvider must be overridden in main.dart');
});

Future<Isar> initDatabase() async {
  final dir = await getApplicationDocumentsDirectory();
  final isar = await Isar.open(
    [
      HabitSchema,
      DailyHabitRecordSchema,
      PrayerRecordSchema,
      NotificationSettingsSchema,
    ],
    directory: dir.path,
  );
  return isar;
}
