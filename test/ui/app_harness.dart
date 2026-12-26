import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudodoku/controllers/progress_controller.dart';
import 'package:sudodoku/controllers/settings_controller.dart';
import 'package:sudodoku/controllers/transfer_controller.dart';
import 'package:sudodoku/data/level_loader.dart';
import 'package:sudodoku/ui/app.dart';
import 'package:sudoku_core/sudoku_core.dart' hide isUnlocked;

import '../memory_files.dart';
import '../memory_store.dart';

late List<Level> levels;

Future<void> loadTestLevels() async => levels = await loadLevels(rootBundle);

Future<void> startApp(
  WidgetTester tester,
  MemoryStore store, {
  MemoryFiles? files,
  Size size = const Size(390, 844),
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final progress = await ProgressController.load(levels, store);
  addTearDown(progress.dispose);
  files ??= MemoryFiles();
  await tester.pumpWidget(
    SudodokuApp(
      key: UniqueKey(),
      store: store,
      progress: progress,
      transfer: TransferController(
        store: store,
        progress: progress,
        files: files,
        backups: files,
        levelSet: levelSet,
      ),
      settings: await SettingsController.load(store),
    ),
  );
  await tester.pumpAndSettle();
}

extension Play on WidgetTester {
  Future<void> tapOn(Finder finder) async {
    await tap(finder);
    await pumpAndSettle();
  }

  Future<void> pressText(String text) => tapOn(find.text(text));
  Future<void> openLevel(int number) =>
      tapOn(find.byKey(ValueKey('level-$number')));

  Future<void> enter(int cell, int digit) async {
    await tap(find.byKey(ValueKey('cell-$cell')));
    await pump();
    await tap(find.byKey(ValueKey('digit-$digit')));
    await pump();
  }

  /// Taps in the whole solution, leaving out [except].
  Future<void> solve(Level level, {int? except}) async {
    for (var cell = 0; cell < 81; cell++) {
      if (level.givens[cell] == 0 && cell != except) {
        await enter(cell, level.solution[cell]);
      }
    }
    await pumpAndSettle();
  }

  Future<void> makeThreeMistakes(Level level) async {
    final cell = firstEmpty(level);
    for (final digit in wrongDigits(level, cell).take(3)) {
      await enter(cell, digit);
    }
    await pumpAndSettle();
  }
}

int firstEmpty(Level level) => level.givens.cells.indexOf(0);

List<int> wrongDigits(Level level, int cell) => [
  for (var digit = 1; digit <= 9; digit++)
    if (digit != level.solution[cell]) digit,
];

/// [digit] as shown in [cell], placed or as a note.
Finder digitIn(int cell, int digit) => find.descendant(
  of: find.byKey(ValueKey('cell-$cell')),
  matching: find.text('$digit'),
);
