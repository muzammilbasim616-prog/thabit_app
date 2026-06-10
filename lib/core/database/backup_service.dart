import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'package:restart_app/restart_app.dart';
import 'package:share_plus/share_plus.dart';

import 'database_provider.dart';
import '../../features/prayers/domain/prayer_record.dart';

final backupServiceProvider = Provider<BackupService>((ref) {
  final isar = ref.watch(databaseProvider);
  return BackupService(isar);
});

class BackupService {
  final Isar _isar;

  BackupService(this._isar);

  /// Exports the current database to a temporary location and shares it.
  Future<bool> exportBackup() async {
    try {
      final dbDirectory = await getApplicationDocumentsDirectory();
      final tempDir = await getTemporaryDirectory();
      
      final dbFile = File('${dbDirectory.path}/default.isar');
      if (!await dbFile.exists()) {
        throw Exception('Database file not found');
      }

      // Create a temporary copy to share
      final backupPath = '${tempDir.path}/thabit_backup.isar';
      final backupFile = File(backupPath);
      if (await backupFile.exists()) {
        await backupFile.delete();
      }

      // Safe backup copy using Isar's copyToFile
      await _isar.copyToFile(backupPath);

      // Share the file via native share sheet
      // ignore: deprecated_member_use
      await Share.shareXFiles(
        [XFile(backupPath, mimeType: 'application/octet-stream')],
        subject: 'Thabit Habit Tracker Backup',
        text: 'Here is your backup file for Thabit Habit Tracker.',
      );

      return true;
    } catch (e) {
      // ignore: avoid_print
      print('Backup export failed: $e');
      return false;
    }
  }

  /// Imports a backup file picked by the user, overwrites the database, and restarts the app.
  Future<String?> importBackup() async {
    try {
      // Pick a file using FilePicker
      final result = await FilePicker.pickFiles(
        type: FileType.any,
      );

      if (result == null || result.files.single.path == null) {
        return 'No file selected';
      }

      final pickedFile = File(result.files.single.path!);
      
      // Validate file extension
      if (!pickedFile.path.endsWith('.isar')) {
        return 'Please select a valid .isar database file';
      }

      final dbDirectory = await getApplicationDocumentsDirectory();
      final targetPath = '${dbDirectory.path}/default.isar';

      // 1. Close current Isar instance
      await _isar.close();

      // 2. Overwrite the database file
      await pickedFile.copy(targetPath);

      // 3. Restart the app natively to reload the database and providers
      await Restart.restartApp();
      
      return null;
    } catch (e) {
      // ignore: avoid_print
      print('Backup import failed: $e');
      return 'Import failed: $e';
    }
  }

  /// Clears all database data.
  Future<bool> resetData() async {
    try {
      await _isar.writeTxn(() async {
        await _isar.clear();
      });
      return true;
    } catch (e) {
      // ignore: avoid_print
      print('Reset data failed: $e');
      return false;
    }
  }

}
