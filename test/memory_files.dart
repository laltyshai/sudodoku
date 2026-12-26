import 'package:sudodoku/data/backup_store.dart';
import 'package:sudodoku/data/file_dialogs.dart';

/// Stands in for the player's file dialogs and the backup file.
class MemoryFiles implements FileDialogs, BackupStore {
  /// The file that the player picks, or null for pressing cancel.
  String? chosen;
  var cancelSaving = false;
  var failing = false;

  /// Exported files by name.
  final saved = <String, String>{};
  String? backup;

  @override
  Future<bool> save(String name, String text) async {
    if (failing) throw StateError('disk full');
    if (cancelSaving) return false;
    saved[name] = text;
    return true;
  }

  @override
  Future<String?> open() async => chosen;

  @override
  Future<String?> read() async => backup;

  @override
  Future<void> write(String text) async {
    if (failing) throw StateError('disk full');
    backup = text;
  }
}
