import 'package:isar/isar.dart';

part 'notification_settings.g.dart';

@collection
class NotificationSettings {
  Id id = 0; // Singleton

  bool globalNotificationsEnabled = true;
  bool fajrEnabled = true;
  bool dhuhrEnabled = true;
  bool asrEnabled = true;
  bool maghribEnabled = true;
  bool ishaEnabled = true;
}
