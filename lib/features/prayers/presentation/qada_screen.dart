import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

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
      ),
      body: qadaAsync.when(
        data: (records) {
          if (records.isEmpty) {
            return const Center(
              child: Text(
                'Alhamdulillah!\nYou have no pending Qada.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: Colors.grey),
              ),
            );
          }

          // Group by type for a better UI breakdown
          final grouped = <PrayerType, List<PrayerRecord>>{};
          for (var record in records) {
            grouped.putIfAbsent(record.type, () => []).add(record);
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: grouped.entries.map((entry) {
              final type = entry.key;
              final typeRecords = entry.value;
              return _buildQadaSection(context, ref, type, typeRecords);
            }).toList(),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildQadaSection(BuildContext context, WidgetRef ref, PrayerType type, List<PrayerRecord> records) {
    return Card(
      margin: const EdgeInsets.only(bottom: 24),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${type.name.toUpperCase()} (${records.length})',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () {
                    // Mark the oldest one as complete
                    if (records.isNotEmpty) {
                      _markAsComplete(ref, records.first.id);
                    }
                  },
                  child: const Text('Recover One'),
                )
              ],
            ),
            const Divider(),
            ...records.take(5).map((record) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Missed on ${record.date.toString().split(' ')[0]}'),
              trailing: IconButton(
                icon: const Icon(Icons.check_circle_outline, color: Colors.green),
                onPressed: () => _markAsComplete(ref, record.id),
              ),
            )),
            if (records.length > 5)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text('+ ${records.length - 5} more...', style: const TextStyle(color: Colors.grey)),
              )
          ],
        ),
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
