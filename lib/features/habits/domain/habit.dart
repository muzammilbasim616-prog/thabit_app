import 'package:isar/isar.dart';

part 'habit.g.dart';

@collection
class Habit {
  Id id = Isar.autoIncrement;

  late String title;
  
  String? icon;
  
  /// High, Medium, Low priority
  int priority = 1;

  /// true if it's a daily recurring habit, false if it's a one-time task
  bool isRecurring = true;

  bool reminderEnabled = false;
  
  String? notes;
  
  DateTime createdAt = DateTime.now();
}

@collection
class DailyHabitRecord {
  Id id = Isar.autoIncrement;

  @Index()
  late DateTime date;

  late int habitId;

  /// Whether the habit was completed on this date
  bool isCompleted = false;

  /// Whether the habit was skipped on this date
  bool isSkipped = false;

  String? notes;
}
