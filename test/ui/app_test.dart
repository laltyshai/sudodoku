import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sudodoku/data/level_loader.dart';
import 'package:sudoku_core/sudoku_core.dart' hide isUnlocked;

import '../memory_files.dart';
import '../memory_store.dart';
import 'app_harness.dart';

void main() {
  late MemoryStore store;

  setUpAll(loadTestLevels);
  setUp(() => store = MemoryStore());

  testWidgets('only the first level is open at the start', (tester) async {
    await startApp(tester, store);
    expect(find.text('Play level 1'), findsOneWidget);
    await tester.openLevel(2);
    expect(find.text('Play level 1'), findsOneWidget, reason: 'still here');
    await tester.openLevel(1);
    expect(find.text('Level 1 · Easy'), findsOneWidget);
  });

  testWidgets('a level can be won, and leads to the next', (tester) async {
    await startApp(tester, store);
    await tester.pressText('Play level 1');
    await tester.pump(const Duration(seconds: 65));
    await tester.solve(levels[0]);

    expect(find.text('Level complete'), findsOneWidget);
    expect(find.textContaining('best 1:0'), findsOneWidget);
    expect(find.textContaining('Streak: 1 day'), findsOneWidget);
    expect(store.results[1]!.wins, 1);
    expect(store.games, isEmpty);

    await tester.pressText('Next level');
    expect(find.text('Level 2 · Easy'), findsOneWidget);
    await tester.tapOn(find.byType(BackButton));
    expect(find.text('Play level 2'), findsOneWidget);
    expect(find.textContaining('Streak: 1 day'), findsOneWidget);
  });

  testWidgets('three mistakes end the attempt, and restart plays on', (
    tester,
  ) async {
    await startApp(tester, store);
    await tester.pressText('Play level 1');
    await tester.makeThreeMistakes(levels[0]);
    expect(find.text('Three mistakes'), findsOneWidget);
    expect(find.text('Mistakes 3/3'), findsOneWidget);
    expect(find.text('Next level'), findsNothing);

    await tester.pressText('Restart');
    expect(find.text('Mistakes 0/3'), findsOneWidget);
    await tester.solve(levels[0]);
    expect(find.text('Level complete'), findsOneWidget);
    expect((store.results[1]!.wins, store.results[1]!.losses), (1, 1));
  });

  testWidgets('an unfinished level continues where it was left', (
    tester,
  ) async {
    final cell = firstEmpty(levels[0]);
    final digit = levels[0].solution[cell];
    await startApp(tester, store);
    await tester.pressText('Play level 1');
    await tester.enter(cell, digit);
    await tester.tapOn(find.byType(BackButton));
    expect(find.text('Continue level 1'), findsOneWidget);

    // A new app on the same data, as after closing it.
    await startApp(tester, store);
    await tester.pressText('Continue level 1');
    expect(digitIn(cell, digit), findsOneWidget);
    await tester.pressText('Undo');
    expect(digitIn(cell, digit), findsNothing);
  });

  testWidgets('notes, erase, undo, redo and hints work', (tester) async {
    final cell = firstEmpty(levels[0]);
    final digit = levels[0].solution[cell];
    final wrong = wrongDigits(levels[0], cell).first;
    await startApp(tester, store);
    await tester.pressText('Play level 1');

    await tester.pressText('Notes off');
    await tester.enter(cell, wrong);
    expect(digitIn(cell, wrong), findsOneWidget);
    expect(find.text('Mistakes 0/3'), findsOneWidget);
    await tester.pressText('Erase');
    expect(digitIn(cell, wrong), findsNothing);
    await tester.pressText('Undo');
    expect(digitIn(cell, wrong), findsOneWidget);
    await tester.pressText('Redo');
    expect(digitIn(cell, wrong), findsNothing);

    await tester.pressText('Hint (3)');
    expect(digitIn(cell, digit), findsOneWidget);
    expect(find.text('Hint (2)'), findsOneWidget);
  });

  testWidgets('asks for a cell when none is selected', (tester) async {
    await startApp(tester, store);
    await tester.pressText('Play level 1');
    await tester.tapOn(find.text('Hint (3)'));
    expect(find.text('Select a cell first'), findsOneWidget);
    expect(find.text('Hint (3)'), findsOneWidget);
  });

  testWidgets('pausing hides the board and stops the clock', (tester) async {
    await startApp(tester, store);
    await tester.pressText('Play level 1');
    await tester.tapOn(find.byTooltip('Pause'));
    expect(find.byKey(const ValueKey('cell-0')), findsNothing);
    final time = tester.widget<Text>(find.textContaining('0:0')).data!;
    await tester.pump(const Duration(minutes: 5));
    expect(find.text(time), findsOneWidget);
    await tester.pressText('Resume');
    expect(find.byKey(const ValueKey('cell-0')), findsOneWidget);
  });

  testWidgets('restarting mid-game asks first', (tester) async {
    final cell = firstEmpty(levels[0]);
    final digit = levels[0].solution[cell];
    await startApp(tester, store);
    await tester.pressText('Play level 1');
    await tester.enter(cell, digit);
    await tester.tapOn(find.byTooltip('Restart level'));
    await tester.pressText('Cancel');
    expect(digitIn(cell, digit), findsOneWidget);
    await tester.tapOn(find.byTooltip('Restart level'));
    await tester.pressText('Restart');
    expect(digitIn(cell, digit), findsNothing);
  });

  testWidgets('finished digits are switched off on the number pad', (
    tester,
  ) async {
    await startApp(tester, store);
    await tester.pressText('Play level 1');
    final open = firstEmpty(levels[0]);
    await tester.solve(levels[0], except: open);
    final last = levels[0].solution[open];
    final finished = last == 1 ? 2 : 1;
    await tester.enter(open, finished);
    expect(find.text('Mistakes 0/3'), findsOneWidget);
    await tester.enter(open, last);
    await tester.pumpAndSettle();
    expect(find.text('Level complete'), findsOneWidget);
  });

  testWidgets('settings apply and are remembered', (tester) async {
    await startApp(tester, store);
    await tester.tapOn(find.byTooltip('Settings'));
    await tester.pressText('Dark');
    await tester.pressText('Show timer');
    await tester.pressText('Unlock all levels');

    await startApp(tester, store);
    final context = tester.element(find.text('Play level 1'));
    expect(Theme.of(context).brightness, Brightness.dark);
    await tester.openLevel(12);
    expect(find.text('Level 12 · Medium'), findsOneWidget);
    expect(find.text('0:00'), findsNothing);
  });

  testWidgets('statistics add up, and progress can be deleted', (tester) async {
    final today = clock.now();
    store.winDays.addAll([Day.of(today), Day.of(today).previous]);
    store.results[1] = const LevelResult().afterLoss().afterWin(
      const Duration(minutes: 3),
      today,
    );
    store.results[2] = const LevelResult().afterWin(
      const Duration(minutes: 2, seconds: 5),
      today,
    );
    await startApp(tester, store);
    expect(find.text('Play level 3'), findsOneWidget);
    await tester.tapOn(find.byTooltip('Statistics'));
    expect(find.text('2 days'), findsNWidgets(2));
    expect(find.text('2 of 10 levels finished'), findsOneWidget);
    expect(find.text('Fastest 2:05'), findsOneWidget);
    await tester.tapOn(find.byType(BackButton));

    await tester.tapOn(find.byTooltip('Settings'));
    await tester.pressText('Delete all progress');
    await tester.pressText('Cancel');
    expect(store.results, isNotEmpty);
    await tester.pressText('Delete all progress');
    await tester.pressText('Delete');
    expect(store.results, isEmpty);
    await tester.tapOn(find.byType(BackButton));
    expect(find.text('Play level 1'), findsOneWidget);
  });

  for (final (name, size, textScale) in [
    ('small phone, large text', const Size(320, 568), 2.0),
    ('landscape phone', const Size(740, 360), 1.0),
    ('landscape phone, large text', const Size(640, 320), 2.0),
    ('tablet', const Size(1024, 1366), 1.3),
  ]) {
    testWidgets('fits on a $name', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final files = MemoryFiles()
        ..chosen = encodeProgress(const Progress(), levelSet: levelSet);
      await startApp(tester, store, files: files, size: size);
      await tester.tapOn(find.byTooltip('Statistics'));
      await tester.tapOn(find.byType(BackButton));
      await tester.tapOn(find.byTooltip('Settings'));
      await tester.scrollUntilVisible(find.text('Import progress'), 100);
      await tester.ensureVisible(find.text('Import progress'));
      await tester.pumpAndSettle();
      await tester.pressText('Import progress');
      expect(find.text('Import progress?'), findsOneWidget);
      await tester.pressText('Cancel');
      await tester.tapOn(find.byType(BackButton));
      await tester.pressText('Play level 1');
      final board = tester.getSize(find.byKey(const ValueKey('cell-0')));
      expect(board.width, greaterThan(20), reason: 'cells stay tappable');
      await tester.tapOn(find.byTooltip('Pause'));
      await tester.pressText('Resume');
      await tester.makeThreeMistakes(levels[0]);
      expect(find.text('Three mistakes'), findsOneWidget);
    });
  }
}
