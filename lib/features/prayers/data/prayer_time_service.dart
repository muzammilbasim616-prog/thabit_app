import 'package:adhan/adhan.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import '../../../core/notifications/notification_service.dart';

final prayerTimeServiceProvider = Provider<PrayerTimeService>((ref) {
  final notificationService = ref.watch(notificationServiceProvider);
  return PrayerTimeService(notificationService);
});

class PrayerTimeService {
  final NotificationService _notificationService;
  
  // Defaulting to Mecca coordinates for demonstration.
  // In a real app, this would come from a SettingsProvider/Geolocator
  final double _latitude = 21.4225;
  final double _longitude = 39.8262;

  PrayerTimeService(this._notificationService);

  Future<void> scheduleDailyPrayers() async {
    final coordinates = Coordinates(_latitude, _longitude);
    
    // Using Muslim World League parameters as a standard default
    final params = CalculationMethod.muslim_world_league.getParameters();
    params.madhab = Madhab.shafi;
    
    final date = DateComponents.from(DateTime.now());
    final prayerTimes = PrayerTimes(coordinates, date, params);

    // Schedule notifications for each prayer time
    _schedulePrayer(0, 'Fajr', prayerTimes.fajr);
    _schedulePrayer(1, 'Dhuhr', prayerTimes.dhuhr);
    _schedulePrayer(2, 'Asr', prayerTimes.asr);
    _schedulePrayer(3, 'Maghrib', prayerTimes.maghrib);
    _schedulePrayer(4, 'Isha', prayerTimes.isha);
  }

  Future<void> _schedulePrayer(int id, String name, DateTime time) async {
    // Only schedule if the time is in the future
    if (time.isAfter(DateTime.now())) {
      await _notificationService.schedulePrayerReminder(
        id, 
        'Time for $name', 
        'It is time to pray $name.', 
        time
      );
    }
  }
}
