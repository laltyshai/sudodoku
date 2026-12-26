import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudodoku/controllers/progress_controller.dart';
import 'package:sudodoku/controllers/settings_controller.dart';
import 'package:sudodoku/data/database.dart';
import 'package:sudodoku/data/drift_progress_store.dart';
import 'package:sudodoku/data/settings_store.dart';
import 'package:sudodoku/ui/app.dart';

import 'app_harness.dart';

/// Plays on a database file, set up the same way as in `main`.
void main() {
  setUpAll(loadTestLevels);

  testWidgets('progress and settings survive closing the app', (tester) async {
    // The file is only ever open once at a time.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final folder = Directory.systemTemp.createTempSync('sudodoku_ui_test');
    addTearDown(() => folder.deleteSync(recursive: true));
    tester.view
      ..physicalSize = const Size(390, 844)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    /// Starts the app, uses it with [use] and closes it again.
    Future<void> session(Future<void> Function() use) async {
      final database = AppDatabase(
        NativeDatabase(File('${folder.path}/progress.sqlite')),
      );
      final store = DriftProgressStore(database);
      final progress = await ProgressController.load(levels, store);
      await tester.pumpWidget(
        SudodokuApp(
          key: UniqueKey(),
          store: store,
          progress: progress,
          settings: await SettingsController.load(DriftSettingsStore(database)),
        ),
      );
      await tester.pumpAndSettle();
      await use();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await database.close();
      progress.dispose();
    }

    final cell = firstEmpty(levels[1]);
    final digit = levels[1].solution[cell];

    await session(() async {
      await tester.tapOn(find.byTooltip('Settings'));
      await tester.pressText('Dark');
      await tester.tapOn(find.byType(BackButton));
      await tester.pressText('Play level 1');
      await tester.solve(levels[0]);
      expect(find.textContaining('Streak: 1 day'), findsOneWidget);
      await tester.pressText('Next level');
      await tester.enter(cell, digit);
    });

    await session(() async {
      final button = find.text('Continue level 2');
      expect(Theme.of(tester.element(button)).brightness, Brightness.dark);
      expect(find.text('Streak: 1 day'), findsOneWidget);
      await tester.tapOn(button);
      expect(digitIn(cell, digit), findsOneWidget);
    });
  });
}
