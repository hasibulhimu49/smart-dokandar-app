/// Backup files: the whole ledger as one JSON document the shopkeeper can
/// keep outside the phone and bring back later.
library;

import 'dart:convert';

import 'models.dart';

const _format = 'smartdokandar-backup';

class BackupFile {
  const BackupFile({required this.ledger, required this.savedAt});
  final LedgerData ledger;
  final DateTime? savedAt;
}

/// The file is not a backup made by this app, or it is damaged.
class BackupUnreadable implements Exception {
  const BackupUnreadable();
}

String encodeBackup(LedgerData data, {DateTime? now}) => jsonEncode({
  'format': _format,
  'version': 1,
  'savedAt': (now ?? DateTime.now()).toIso8601String(),
  'ledger': data.toJson(),
});

/// Throws [BackupUnreadable] unless [text] is a complete backup.
BackupFile decodeBackup(String text) {
  try {
    final j = jsonDecode(text);
    if (j is! Map || j['format'] != _format || j['ledger'] is! Map) {
      throw const BackupUnreadable();
    }
    final ledger = LedgerData.fromJson(
      Map<String, dynamic>.from(j['ledger'] as Map),
    );
    if (ledger.shop == null) throw const BackupUnreadable();
    return BackupFile(
      ledger: ledger,
      savedAt: DateTime.tryParse(j['savedAt'] as String? ?? ''),
    );
  } on BackupUnreadable {
    rethrow;
  } catch (_) {
    throw const BackupUnreadable();
  }
}

/// How old the last backup file may get before the owner is reminded.
const backupEvery = Duration(days: 7);

/// Whether to remind the owner to save a backup file: there is something to
/// lose, no file was saved within [backupEvery], and the reminder was not
/// put off until later.
bool backupDue(LedgerData d, {required DateTime now}) {
  if (d.txns.isEmpty) return false;
  final snoozed = d.settings.backupSnoozedUntil;
  if (snoozed != null && now.isBefore(snoozed)) return false;
  final last = d.settings.lastBackup;
  return last == null || now.difference(last) >= backupEvery;
}

/// File name such as `smartdokandar-2026-12-02.json`.
String backupFileName(DateTime now) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'smartdokandar-${now.year}-${two(now.month)}-${two(now.day)}.json';
}
