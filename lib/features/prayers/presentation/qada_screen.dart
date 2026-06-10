import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';

import '../data/prayer_repository.dart';
import '../domain/prayer_record.dart';

final pendingQadaProvider = FutureProvider<List<PrayerRecord>>((ref) async {
  final repository = ref.watch(prayerRepositoryProvider);
  return repository.getPendingQada();
});

class QadaScreen extends ConsumerWidget {
  const QadaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qadaAsync = ref.watch(pendingQadaProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Qada Management'),
        centerTitle: true,
      ),
      body: qadaAsync.when(
        data: (records) {
          if (records.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline, size: 80, color: Colors.green.shade300),
                  const SizedBox(height: 16),
                  const Text(
                    'Alhamdulillah!',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'You have no pending Qada prayers.',
                    style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
                  ),
                ],
              ),
            );
          }

          // Group by type for a better UI breakdown
          final grouped = <PrayerType, List<PrayerRecord>>{};
          for (var record in records) {
            grouped.putIfAbsent(record.type, () => []).add(record);
          }

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            children: [
              Text(
                'Pending Prayers',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ...grouped.entries.map((entry) {
                final type = entry.key;
                final typeRecords = entry.value;
                return _buildQadaSection(context, ref, type, typeRecords);
              }),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildQadaSection(BuildContext context, WidgetRef ref, PrayerType type, List<PrayerRecord> records) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 2,
      shadowColor: colorScheme.shadow.withAlpha(50),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '${records.length}',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        type.name.toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Missed Prayers',
                        style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _markAsComplete(ref, records.first.id),
                  icon: const Icon(Icons.check, size: 18),
                  label: const Text('Recover 1'),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                  ),
                ),
              ],
            ),
          ),
          Theme(
            data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 20),
              title: Text(
                'View specific dates',
                style: TextStyle(fontSize: 14, color: colorScheme.primary, fontWeight: FontWeight.w500),
              ),
              children: [
                const Divider(height: 1),
                const SizedBox(height: 8),
                ...records.take(5).map((record) => ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  leading: Icon(Icons.event_busy, size: 20, color: colorScheme.outline),
                  title: Text(
                    DateFormat.yMMMd().format(record.date),
                    style: const TextStyle(fontSize: 15),
                  ),
                  trailing: OutlinedButton(
                    onPressed: () => _markAsComplete(ref, record.id),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      minimumSize: const Size(0, 36),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text('Recover'),
                  ),
                )),
                if (records.length > 5)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0, bottom: 16.0),
                    child: Text(
                      '+ ${records.length - 5} older dates',
                      style: TextStyle(color: colorScheme.outline, fontStyle: FontStyle.italic),
                    ),
                  )
                else
                  const SizedBox(height: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _markAsComplete(WidgetRef ref, int id) async {
    final repo = ref.read(prayerRepositoryProvider);
    await repo.markQadaCompleted(id);
    // Refresh the list
    ref.invalidate(pendingQadaProvider);
  }
}
