import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:isar/isar.dart';

import '../../../core/database/database_provider.dart';
import '../domain/notification_settings.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final isar = ref.watch(databaseProvider);
  return SettingsRepository(isar);
});

class SettingsRepository {
  final Isar _isar;

  SettingsRepository(this._isar);

  /// Get the current notification settings. 
  /// If they don't exist, this will initialize them with defaults.
  Future<NotificationSettings> getNotificationSettings() async {
    final settings = await _isar.notificationSettings.get(0);
    
    if (settings != null) {
      return settings;
    }

    // Initialize default settings
    final defaultSettings = NotificationSettings();
    await _isar.writeTxn(() async {
      await _isar.notificationSettings.put(defaultSettings);
    });

    return defaultSettings;
  }

  /// Update the notification settings
  Future<void> updateNotificationSettings(NotificationSettings settings) async {
    await _isar.writeTxn(() async {
      await _isar.notificationSettings.put(settings);
    });
  }
}
