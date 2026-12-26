import 'package:clock/clock.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../data/backup_store.dart';
import '../data/file_dialogs.dart';
import '../data/progress_store.dart';
import 'progress_controller.dart';

/// A file that was read and checked, but not imported yet.
typedef ImportPreview = ({Progress file, Progress device});

/// Moves progress to and from files.
class TransferController {
  TransferController({
    required this._store,
    required this._progress,
    required this._files,
    required this._backups,
    required this._levelSet,
  });

  final ProgressStore _store;
  final ProgressController _progress;
  final FileDialogs _files;
  final BackupStore _backups;
  final String _levelSet;

  /// Returns false when the player cancels.
  Future<bool> export() async {
    final text = encodeProgress(await _load(), levelSet: _levelSet);
    return _files.save('sudodoku-${Day.of(clock.now())}.csv', text);
  }

  /// Reads a file chosen by the player, or returns null when they cancel.
  /// Throws a [FormatException] when the file cannot be imported.
  Future<ImportPreview?> openFile() async => _preview(await _files.open());

  /// Reads the backup, or returns null when there is none.
  Future<ImportPreview?> openBackup() async => _preview(await _backups.read());

  /// Adds the file of [preview] to the progress on this device.
  Future<void> merge(ImportPreview preview) =>
      _import((device) => device.merge(preview.file));

  /// Puts the file of [preview] in place of the progress on this device.
  Future<void> replace(ImportPreview preview) => _import((_) => preview.file);

  Future<void> _import(Progress Function(Progress device) change) async {
    final device = await _load();
    // An empty backup would only push out a useful one.
    if (!device.isEmpty) {
      await _backups.write(encodeProgress(device, levelSet: _levelSet));
    }
    await _store.replaceProgress(change(device));
    await _progress.refresh();
  }

  Future<Progress> _load() => _store.loadProgress(_progress.levels);

  Future<ImportPreview?> _preview(String? text) async => text == null
      ? null
      : (
          file: decodeProgress(
            text,
            levels: _progress.levels,
            levelSet: _levelSet,
          ),
          device: await _load(),
        );
}
