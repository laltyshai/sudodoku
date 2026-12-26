import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'controllers/progress_controller.dart';
import 'controllers/settings_controller.dart';
import 'controllers/transfer_controller.dart';
import 'data/backup_store.dart';
import 'data/drift_progress_store.dart';
import 'data/file_dialogs.dart';
import 'data/level_loader.dart';
import 'data/open_database.dart';
import 'data/settings_store.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = openDatabase();
  final store = DriftProgressStore(database);
  final levels = await loadLevels(rootBundle);
  final progress = await ProgressController.load(levels, store);
  runApp(
    SudodokuApp(
      store: store,
      progress: progress,
      transfer: TransferController(
        store: store,
        progress: progress,
        files: SystemFileDialogs(),
        backups: FileBackupStore(getApplicationSupportDirectory),
        levelSet: levelSet,
      ),
      settings: await SettingsController.load(DriftSettingsStore(database)),
    ),
  );
}
