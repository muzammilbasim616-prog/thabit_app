import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'core/database/database_provider.dart';
import 'core/notifications/notification_service.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'features/prayers/data/prayer_time_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final isar = await initDatabase();
  final notificationService = NotificationService();
  await notificationService.init();
  
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(isar),
      notificationServiceProvider.overrideWithValue(notificationService),
    ],
  );

  // Initialize and schedule prayers
  final prayerTimeService = container.read(prayerTimeServiceProvider);
  await prayerTimeService.scheduleDailyPrayers();
  
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const HabitTrackerApp(),
    ),
  );
}

class HabitTrackerApp extends ConsumerWidget {
  const HabitTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Thabit',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ref.watch(themeProvider),
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
