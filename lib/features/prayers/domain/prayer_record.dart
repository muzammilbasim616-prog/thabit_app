import 'package:isar/isar.dart';

part 'prayer_record.g.dart';

@collection
class PrayerRecord {
  Id id = Isar.autoIncrement;

  @Index()
  late DateTime date; // The date this prayer belongs to (normalized to midnight)

  @enumerated
  late PrayerType type;

  @enumerated
  late PrayerStatus status;

  /// If status is missed, this flag determines if qada has been completed for it later
  bool isQadaCompleted = false;

  /// Optional timestamp for when it was actually performed
  DateTime? completedAt;
}

enum PrayerType {
  fajr,
  dhuhr,
  asr,
  maghrib,
  isha
}

enum PrayerStatus {
  pending,
  completedOnTime,
  delayed,
  missed
}
