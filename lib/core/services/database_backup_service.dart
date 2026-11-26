import 'dart:io';
import 'package:file_picker/file_picker.dart';
import '../database/db_balls.dart';

/// Backs up / restores the raw sqlite file. "Backup" and "Export" are the
/// same operation under the hood (write the live db file to a
/// user-chosen location) — the app just exposes both names because the
/// spec lists them separately. Same for "Restore" and "Import".
class DatabaseBackupService {
  static Future<String?> backupOrExportDatabase() async {
    final dbPath = await DBBalls.instance.getDbFilePath();
    final file = File(dbPath);
    if (!await file.exists()) return null;

    final bytes = await file.readAsBytes();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final savePath = await FilePicker.platform.saveFile(
      dialogTitle: 'Save Database Backup',
      fileName: 'cricket_scoring_backup_$timestamp.db',
      bytes: bytes,
    );
    if (savePath == null) return null;

    // file_picker only guarantees the write on some platforms when `bytes`
    // is passed — write it ourselves too so every platform ends up correct.
    await File(savePath).writeAsBytes(bytes, flush: true);
    return savePath;
  }

  /// Returns true if a database was restored. Throws on read/write failure.
  static Future<bool> restoreOrImportDatabase() async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: 'Select Database Backup',
      type: FileType.any,
    );
    if (result == null || result.files.isEmpty) return false;

    final picked = result.files.single;
    final bytes = picked.bytes ?? (picked.path != null ? await File(picked.path!).readAsBytes() : null);
    if (bytes == null) return false;

    final dbPath = await DBBalls.instance.getDbFilePath();
    await DBBalls.instance.closeAndReset();
    await File(dbPath).writeAsBytes(bytes, flush: true);
    return true;
  }
}
