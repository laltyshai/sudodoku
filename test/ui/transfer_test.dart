import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudodoku/data/level_loader.dart';
import 'package:sudoku_core/sudoku_core.dart' hide isUnlocked;

import '../memory_files.dart';
import '../memory_store.dart';
import 'app_harness.dart';

LevelResult won(int seconds) => const LevelResult().afterWin(
  Duration(seconds: seconds),
  DateTime.utc(2026, 12, 20),
);

/// A file from another device, with levels 1 and 2 won.
String fileText() => encodeProgress(
  Progress(
    results: {1: won(50), 2: won(60)},
    winDays: {Day.parse('2026-12-20')},
  ),
  levelSet: levelSet,
);

void main() {
  late MemoryStore store;
  late MemoryFiles files;

  setUpAll(loadTestLevels);
  setUp(() {
    store = MemoryStore();
    files = MemoryFiles();
  });

  Future<void> openSettings(WidgetTester tester) async {
    await startApp(tester, store, files: files);
    await tester.tapOn(find.byTooltip('Settings'));
  }

  testWidgets('exports to a dated file that can be read back', (tester) async {
    store.results[1] = won(50);
    await openSettings(tester);
    await tester.pressText('Export progress');
    expect(find.text('Progress exported'), findsOneWidget);
    expect(files.saved.keys.single, 'sudodoku-${Day.of(clock.now())}.csv');
    final progress = decodeProgress(
      files.saved.values.single,
      levels: levels,
      levelSet: levelSet,
    );
    expect(progress.completedLevels, 1);
  });

  testWidgets('says nothing when saving is cancelled, but does when it fails', (
    tester,
  ) async {
    await openSettings(tester);
    files.cancelSaving = true;
    await tester.pressText('Export progress');
    expect(find.text('Progress exported'), findsNothing);
    files.failing = true;
    await tester.pressText('Export progress');
    expect(find.text('Could not export'), findsOneWidget);
    await tester.pressText('OK');
    files
      ..failing = false
      ..cancelSaving = false;
    await tester.pressText('Export progress');
    expect(find.text('Progress exported'), findsOneWidget);
  });

  testWidgets('merging keeps both, and makes a backup', (tester) async {
    store.results[1] = won(40);
    store.results[3] = won(30);
    files.chosen = fileText();
    await openSettings(tester);
    await tester.pressText('Import progress');
    expect(
      find.textContaining('In the file: 2 completed levels, 0 unfinished'),
      findsOneWidget,
    );
    expect(store.results, hasLength(2), reason: 'only a preview so far');

    await tester.pressText('Merge');
    expect(find.text('Progress imported'), findsOneWidget);
    expect(store.results.keys, unorderedEquals([1, 2, 3]));
    expect(store.results[1]!.bestTime, const Duration(seconds: 40));
    expect(files.backup, isNotNull);
    await tester.tapOn(find.byType(BackButton));
    expect(find.text('Play level 4'), findsOneWidget);
  });

  testWidgets('replacing can be taken back, and that too', (tester) async {
    store.results[3] = won(30);
    files.chosen = fileText();
    await openSettings(tester);
    await tester.pressText('Import progress');
    await tester.pressText('Replace');
    expect(store.results.keys, unorderedEquals([1, 2]));

    for (final expected in [
      [3],
      [1, 2],
    ]) {
      await tester.pressText('Restore backup');
      await tester.pressText('Restore');
      expect(store.results.keys, unorderedEquals(expected));
    }
  });

  testWidgets('cancelling changes nothing', (tester) async {
    store.results[3] = won(30);
    await openSettings(tester);
    await tester.pressText('Import progress');
    expect(find.byType(AlertDialog), findsNothing, reason: 'no file chosen');
    files.chosen = fileText();
    await tester.pressText('Import progress');
    await tester.pressText('Cancel');
    expect(store.results.keys, [3]);
    expect(files.backup, isNull);
  });

  testWidgets('a bad file is explained and changes nothing', (tester) async {
    store.results[3] = won(30);
    files.chosen = fileText().replaceFirst('2026-12-20,', '2026-12-99,');
    await openSettings(tester);
    await tester.pressText('Import progress');
    expect(find.textContaining('Nothing was changed'), findsOneWidget);
    expect(find.textContaining('Line 5: wrong date'), findsOneWidget);
    await tester.pressText('OK');
    expect(store.results.keys, [3]);
    expect(files.backup, isNull);
  });

  testWidgets('without a backup there is no import', (tester) async {
    store.results[3] = won(30);
    files
      ..chosen = fileText()
      ..failing = true;
    await openSettings(tester);
    await tester.pressText('Import progress');
    await tester.pressText('Merge');
    expect(find.textContaining('Nothing was changed'), findsOneWidget);
    expect(store.results.keys, [3]);
  });

  testWidgets('an empty device does not push out the backup', (tester) async {
    files
      ..chosen = fileText()
      ..backup = 'useful';
    await openSettings(tester);
    await tester.pressText('Import progress');
    await tester.pressText('Merge');
    expect(store.results, hasLength(2));
    expect(files.backup, 'useful');
  });

  testWidgets('says when there is no backup yet', (tester) async {
    await openSettings(tester);
    await tester.pressText('Restore backup');
    expect(find.text('There is no backup yet'), findsOneWidget);
  });
}
