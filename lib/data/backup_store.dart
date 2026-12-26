import 'dart:io';

/// Keeps one backup, made before the latest import.
abstract interface class BackupStore {
  /// The backup, or null when there is none.
  Future<String?> read();

  Future<void> write(String text);
}

class FileBackupStore implements BackupStore {
  FileBackupStore(this._folder);

  final Future<Directory> Function() _folder;

  Future<File> get _file async =>
      File('${(await _folder()).path}/backup-before-import.csv');

  @override
  Future<String?> read() async {
    final file = await _file;
    return await file.exists() ? file.readAsString() : null;
  }

  @override
  Future<void> write(String text) async {
    final file = await _file;
    // Renaming last, so that a crash cannot leave half a backup.
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(text, flush: true);
    await temporary.rename(file.path);
  }
}
