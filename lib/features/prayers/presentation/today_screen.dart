import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';

import 'today_controller.dart';
import '../domain/prayer_record.dart';
import '../../habits/presentation/today_habits_controller.dart';
import '../../habits/domain/habit.dart';
import '../../habits/presentation/add_habit_modal.dart';

class TodayScreen extends ConsumerWidget {
  final Widget? topWidget;
  final bool showFab;
  const TodayScreen({super.key, this.topWidget, this.showFab = true});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: SafeArea(
        child: TodayView(topWidget: topWidget),
      ),
      floatingActionButton: showFab ? FloatingActionButton(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            builder: (context) => const AddHabitModal(),
          );
        },
        child: const Icon(Icons.add),
      ) : null,
    );
  }
}

class TodayView extends ConsumerWidget {
  final Widget? topWidget;
  const TodayView({super.key, this.topWidget});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(selectedDateProvider);
    final prayersAsync = ref.watch(todayPrayersProvider);
    final habitsAsync = ref.watch(todayHabitsProvider);

    return CustomScrollView(
      slivers: [
        if (topWidget != null)
          SliverToBoxAdapter(child: topWidget!),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(selectedDate),
                const SizedBox(height: 32),
                Text('Prayers', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                _buildPrayersSection(prayersAsync, ref),
                const SizedBox(height: 32),
                Text('Habits', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                _buildHabitsSection(habitsAsync, ref),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(DateTime date) {
    final greeting = _getGreeting();
    final formattedDate = DateFormat('EEEE, MMMM d').format(date);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(greeting, style: const TextStyle(fontSize: 16, color: Colors.grey)),
        const SizedBox(height: 4),
        Text(formattedDate, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
      ],
    );
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  Widget _buildPrayersSection(AsyncValue<List<PrayerRecord>> prayersAsync, WidgetRef ref) {
    return prayersAsync.when(
      data: (prayers) {
        return Column(
          children: prayers.map((prayer) => _PrayerCard(prayer: prayer)).toList(),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error: $e')),
    );
  }

  Widget _buildHabitsSection(AsyncValue<List<DailyHabitRecord>> habitsAsync, WidgetRef ref) {
    return habitsAsync.when(
      data: (records) {
        if (records.isEmpty) {
          return const Text('No habits yet. Tap + to add one.', style: TextStyle(color: Colors.grey));
        }
        return Column(
          children: records.map((record) => _HabitCard(record: record)).toList(),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, st) => Center(child: Text('Error: $e')),
    );
  }
}

class _PrayerCard extends ConsumerWidget {
  final PrayerRecord prayer;

  const _PrayerCard({required this.prayer});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = _getStatusColor(prayer.status, context);
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          final newStatus = prayer.status == PrayerStatus.completedOnTime 
              ? PrayerStatus.pending 
              : PrayerStatus.completedOnTime;
          ref.read(todayPrayersProvider.notifier).updateStatus(prayer.id, newStatus);
        },
        onLongPress: () {
          _showStatusOptions(context, ref);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 28, // Reduced from 40
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  prayer.type.name.toUpperCase(),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
              _buildStatusIndicator(prayer.status, color),
            ],
          ),
        ),
      ),
    );
  }

  void _showStatusOptions(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.access_time, color: Colors.orange),
              title: const Text('Delayed'),
              onTap: () {
                ref.read(todayPrayersProvider.notifier).updateStatus(prayer.id, PrayerStatus.delayed);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.close, color: Colors.red),
              title: const Text('Missed (Qada)'),
              onTap: () {
                ref.read(todayPrayersProvider.notifier).updateStatus(prayer.id, PrayerStatus.missed);
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.refresh),
              title: const Text('Reset to Pending'),
              onTap: () {
                ref.read(todayPrayersProvider.notifier).updateStatus(prayer.id, PrayerStatus.pending);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(PrayerStatus status, BuildContext context) {
    switch (status) {
      case PrayerStatus.completedOnTime:
        return Colors.green.shade400;
      case PrayerStatus.delayed:
        return Colors.orange.shade400;
      case PrayerStatus.missed:
        return Colors.red.shade400;
      case PrayerStatus.pending:
        return Theme.of(context).colorScheme.surfaceContainerHighest;
    }
  }

  Widget _buildStatusIndicator(PrayerStatus status, Color color) {
    if (status == PrayerStatus.pending) {
      return Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.grey, width: 2),
        ),
      );
    }
    
    IconData icon;
    if (status == PrayerStatus.completedOnTime) {
      icon = Icons.check;
    } else if (status == PrayerStatus.delayed) {
      icon = Icons.access_time;
    } else {
      icon = Icons.close;
    }

    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
      child: Icon(icon, size: 16, color: Colors.white),
    );
  }
}

class _HabitCard extends ConsumerWidget {
  final DailyHabitRecord record;

  const _HabitCard({required this.record});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitAsync = ref.watch(habitDetailsProvider(record.habitId));

    return habitAsync.when(
      data: (habit) {
        if (habit == null) return const SizedBox.shrink();
        
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              ref.read(todayHabitsProvider.notifier).toggleCompletion(record);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0), // Reduced vertical padding
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      habit.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        decoration: record.isCompleted ? TextDecoration.lineThrough : null,
                        color: record.isCompleted ? Colors.grey : null,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 32,
                    width: 32,
                    child: Checkbox(
                      value: record.isCompleted,
                      onChanged: (_) {
                        ref.read(todayHabitsProvider.notifier).toggleCompletion(record);
                      },
                      activeColor: Colors.blue.shade400,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, // Removes massive 48px constraint
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => const Card(child: ListTile(title: Text('Loading...'))),
      error: (_, _) => const SizedBox.shrink(),
    );
  }
}
