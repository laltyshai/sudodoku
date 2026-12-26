import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'controllers/progress_controller.dart';
import 'controllers/settings_controller.dart';
import 'data/drift_progress_store.dart';
import 'data/level_loader.dart';
import 'data/open_database.dart';
import 'data/settings_store.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = openDatabase();
  final store = DriftProgressStore(database);
  final levels = await loadLevels(rootBundle);
  runApp(
    SudodokuApp(
      store: store,
      progress: await ProgressController.load(levels, store),
      settings: await SettingsController.load(DriftSettingsStore(database)),
    ),
  );
}
