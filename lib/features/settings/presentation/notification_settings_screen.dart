import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../data/settings_repository.dart';
import '../domain/notification_settings.dart';
import '../../prayers/data/prayer_time_service.dart';

final notificationSettingsProvider = FutureProvider<NotificationSettings>((ref) {
  final repo = ref.watch(settingsRepositoryProvider);
  return repo.getNotificationSettings();
});

class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(notificationSettingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Settings'),
      ),
      body: settingsAsync.when(
        data: (settings) => _buildSettingsList(context, ref, settings),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildSettingsList(BuildContext context, WidgetRef ref, NotificationSettings settings) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 16),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text('Master Control', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: colorScheme.primary)),
        ),
        SwitchListTile(
          title: const Text('Allow All Notifications', style: TextStyle(fontWeight: FontWeight.bold)),
          subtitle: const Text('Turn on or off all prayer reminders'),
          value: settings.globalNotificationsEnabled,
          activeThumbColor: colorScheme.primary,
          onChanged: (val) async {
            settings.globalNotificationsEnabled = val;
            await _updateAndReschedule(ref, settings);
          },
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text('Individual Prayers', style: Theme.of(context).textTheme.titleSmall?.copyWith(color: colorScheme.primary)),
        ),
        _buildPrayerToggle(
          title: 'Fajr',
          value: settings.fajrEnabled,
          isEnabled: settings.globalNotificationsEnabled,
          onChanged: (val) async {
            settings.fajrEnabled = val;
            await _updateAndReschedule(ref, settings);
          },
        ),
        _buildPrayerToggle(
          title: 'Dhuhr',
          value: settings.dhuhrEnabled,
          isEnabled: settings.globalNotificationsEnabled,
          onChanged: (val) async {
            settings.dhuhrEnabled = val;
            await _updateAndReschedule(ref, settings);
          },
        ),
        _buildPrayerToggle(
          title: 'Asr',
          value: settings.asrEnabled,
          isEnabled: settings.globalNotificationsEnabled,
          onChanged: (val) async {
            settings.asrEnabled = val;
            await _updateAndReschedule(ref, settings);
          },
        ),
        _buildPrayerToggle(
          title: 'Maghrib',
          value: settings.maghribEnabled,
          isEnabled: settings.globalNotificationsEnabled,
          onChanged: (val) async {
            settings.maghribEnabled = val;
            await _updateAndReschedule(ref, settings);
          },
        ),
        _buildPrayerToggle(
          title: 'Isha',
          value: settings.ishaEnabled,
          isEnabled: settings.globalNotificationsEnabled,
          onChanged: (val) async {
            settings.ishaEnabled = val;
            await _updateAndReschedule(ref, settings);
          },
        ),
      ],
    );
  }

  Widget _buildPrayerToggle({
    required String title,
    required bool value,
    required bool isEnabled,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      title: Text(title),
      value: value,
      onChanged: isEnabled ? onChanged : null,
    );
  }

  Future<void> _updateAndReschedule(WidgetRef ref, NotificationSettings settings) async {
    // 1. Save to database
    final repo = ref.read(settingsRepositoryProvider);
    await repo.updateNotificationSettings(settings);
    
    // 2. Reschedule notifications with the new rules
    final prayerTimeService = ref.read(prayerTimeServiceProvider);
    await prayerTimeService.scheduleDailyPrayers();
    
    // 3. Refresh UI
    ref.invalidate(notificationSettingsProvider);
  }
}
