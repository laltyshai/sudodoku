import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'database.dart';

/// Opens the player's database in the app's private folder.
AppDatabase openDatabase() => AppDatabase(
  driftDatabase(
    name: 'sudodoku',
    native: const DriftNativeOptions(
      databaseDirectory: getApplicationSupportDirectory,
    ),
  ),
);
