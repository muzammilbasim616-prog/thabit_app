import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:isar/isar.dart';

import '../../../core/database/database_provider.dart';
import '../domain/prayer_record.dart';

final prayerRepositoryProvider = Provider<PrayerRepository>((ref) {
  final isar = ref.watch(databaseProvider);
  return PrayerRepository(isar);
});

class PrayerRepository {
  final Isar _isar;

  PrayerRepository(this._isar);

  /// Get the prayer records for a specific date. 
  /// If they don't exist, this will initialize them as pending.
  Future<List<PrayerRecord>> getPrayersForDate(DateTime date) async {
    final normalizedDate = DateTime(date.year, date.month, date.day);
    
    final existingRecords = await _isar.prayerRecords
        .filter()
        .dateEqualTo(normalizedDate)
        .sortByType()
        .findAll();

    if (existingRecords.length == 5) {
      return existingRecords;
    }

    // Initialize missing records
    final newRecords = <PrayerRecord>[];
    for (final type in PrayerType.values) {
      if (!existingRecords.any((r) => r.type == type)) {
        newRecords.add(PrayerRecord()
          ..date = normalizedDate
          ..type = type
          ..status = PrayerStatus.pending);
      }
    }

    if (newRecords.isNotEmpty) {
      await _isar.writeTxn(() async {
        await _isar.prayerRecords.putAll(newRecords);
      });
      existingRecords.addAll(newRecords);
      existingRecords.sort((a, b) => a.type.index.compareTo(b.type.index));
    }

    return existingRecords;
  }

  /// Updates the status of a specific prayer record
  Future<void> updatePrayerStatus(Id id, PrayerStatus status) async {
    await _isar.writeTxn(() async {
      final record = await _isar.prayerRecords.get(id);
      if (record != null) {
        record.status = status;
        if (status == PrayerStatus.completedOnTime || status == PrayerStatus.delayed) {
          record.completedAt = DateTime.now();
        } else {
          record.completedAt = null;
        }
        await _isar.prayerRecords.put(record);
      }
    });
  }

  /// Get all missed prayers that have not been completed as Qada
  Future<List<PrayerRecord>> getPendingQada() async {
    return await _isar.prayerRecords
        .filter()
        .statusEqualTo(PrayerStatus.missed)
        .and()
        .isQadaCompletedEqualTo(false)
        .sortByDate()
        .findAll();
  }

  /// Get total count of pending Qada for a specific prayer type
  Future<int> getPendingQadaCount(PrayerType type) async {
    return await _isar.prayerRecords
        .filter()
        .typeEqualTo(type)
        .and()
        .statusEqualTo(PrayerStatus.missed)
        .and()
        .isQadaCompletedEqualTo(false)
        .count();
  }

  /// Marks a specific missed prayer as recovered (Qada completed)
  Future<void> markQadaCompleted(Id id) async {
    await _isar.writeTxn(() async {
      final record = await _isar.prayerRecords.get(id);
      if (record != null && record.status == PrayerStatus.missed) {
        record.isQadaCompleted = true;
        record.completedAt = DateTime.now();
        await _isar.prayerRecords.put(record);
      }
    });
  }
}
