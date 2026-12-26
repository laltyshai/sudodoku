import 'dart:io';

import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sudodoku/data/database.dart';
import 'package:sudodoku/data/drift_progress_store.dart';
import 'package:sudodoku/data/settings_store.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../test_level.dart';

Game newGame() => Game(givens: testLevel.givens, solution: testLevel.solution);

GameState wonIn(Duration time) {
  final game = newGame()..addTime(time);
  solveWith(game.enterDigit);
  return game.state;
}

GameState lost() =>
    (newGame()
          ..enterDigit(2, 1)
          ..enterDigit(2, 2)
          ..enterDigit(2, 8))
        .state;

void main() {
  late AppDatabase db;
  late DriftProgressStore store;

  // Each database here has its own file or memory, so none can clash.
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    store = DriftProgressStore(db);
  });
  tearDown(() => db.close());

  test('starts empty', () async {
    expect(await store.loadGame(testLevel), isNull);
    expect(await store.loadResults(), isEmpty);
    expect(await store.loadWinDays(), isEmpty);
  });

  test('keeps the latest save of a game', () async {
    final game = newGame()..enterDigit(2, 1);
    await store.saveGame(testLevel, game.state);
    game.enterDigit(3, 6);
    await store.saveGame(testLevel, game.state);
    final loaded = await store.loadGame(testLevel);
    expect(encodeGame(loaded!), encodeGame(game.state));
    await store.deleteGame(testLevel);
    expect(await store.loadGame(testLevel), isNull);
  });

  test('a damaged save starts the level afresh', () async {
    await db
        .into(db.savedGames)
        .insert(
          SavedGamesCompanion.insert(
            level: Value(testLevel.number),
            data: 'v1|oops',
          ),
        );
    expect(await store.loadGame(testLevel), isNull);
  });

  test('a win records the result and the day, and ends the game', () async {
    final at = DateTime(2026, 12, 23, 23, 59, 59);
    await store.saveGame(testLevel, newGame().state);
    await store.finishGame(
      testLevel,
      wonIn(const Duration(minutes: 5)),
      at: at,
    );
    await store.finishGame(
      testLevel,
      wonIn(const Duration(minutes: 6)),
      at: at,
    );
    final result = (await store.loadResults())[testLevel.number]!;
    expect((result.wins, result.losses), (2, 0));
    expect(result.bestTime, const Duration(minutes: 5));
    expect(result.firstWonAt!.isAtSameMomentAs(at), isTrue);
    expect(await store.loadWinDays(), {Day.parse('2026-12-23')});
    expect(await store.loadGame(testLevel), isNull);
  });

  test('a loss does not count for the streak', () async {
    await store.finishGame(testLevel, lost(), at: DateTime(2026, 12, 23));
    final result = (await store.loadResults())[testLevel.number]!;
    expect((result.losses, result.isCompleted), (1, false));
    expect(result.bestTime, isNull);
    expect(await store.loadWinDays(), isEmpty);
  });

  test('an unfinished game cannot be recorded', () {
    expect(
      () => store.finishGame(testLevel, newGame().state, at: DateTime(2026)),
      throwsArgumentError,
    );
  });

  test('a failed win changes nothing at all', () async {
    await store.saveGame(testLevel, newGame().state);
    await db.customStatement('DROP TABLE win_days');
    await expectLater(
      store.finishGame(
        testLevel,
        wonIn(const Duration(minutes: 5)),
        at: DateTime(2026, 12, 23),
      ),
      throwsA(anything),
    );
    expect(await store.loadResults(), isEmpty);
    expect(await store.loadGame(testLevel), isNotNull);
  });

  test('lists unfinished levels, and clearing removes all progress', () async {
    await store.finishGame(
      testLevel,
      wonIn(const Duration(minutes: 5)),
      at: DateTime(2026, 12, 23),
    );
    await store.saveGame(testLevel, newGame().state);
    expect(await store.loadSavedLevels(), {testLevel.number});
    await store.clear();
    expect(await store.loadSavedLevels(), isEmpty);
    expect(await store.loadResults(), isEmpty);
    expect(await store.loadWinDays(), isEmpty);
  });

  test(
    'settings keep their latest value, also when clearing progress',
    () async {
      final settings = DriftSettingsStore(db);
      expect(await settings.loadSettings(), isEmpty);
      await settings.saveSetting('theme', 'light');
      await settings.saveSetting('theme', 'dark');
      await store.clear();
      expect(await settings.loadSettings(), {'theme': 'dark'});
    },
  );

  test('replaces all progress with what was loaded, undo included', () async {
    final at = DateTime(2026, 12, 23, 18, 30, 5, 123);
    await store.finishGame(
      testLevel,
      wonIn(const Duration(minutes: 5)),
      at: at,
    );
    await store.finishGame(testLevel, lost(), at: at);
    final game = newGame()..enterDigit(2, 1);
    await store.saveGame(testLevel, game.state);
    final before = await store.loadProgress([testLevel]);
    final text = encodeProgress(before, levelSet: 'test');
    expect((before.completedLevels, before.games.length), (1, 1));

    await store.replaceProgress(const Progress());
    expect((await store.loadProgress([testLevel])).isEmpty, isTrue);
    await store.replaceProgress(before);
    await store.replaceProgress(before);
    final after = await store.loadProgress([testLevel]);
    expect(encodeProgress(after, levelSet: 'test'), text);
    expect(after.games[testLevel.number]!.canUndo, isTrue);
  });

  test('a failed replacement keeps the old progress', () async {
    await store.finishGame(testLevel, lost(), at: DateTime(2026, 12, 23));
    await store.saveGame(testLevel, newGame().state);
    // Refuses the last of the three tables to be written.
    await db.customStatement(
      'CREATE TRIGGER refuse BEFORE INSERT ON saved_games '
      "BEGIN SELECT RAISE(ABORT, 'refused'); END",
    );
    await expectLater(
      store.replaceProgress(
        Progress(
          winDays: {Day.parse('2026-12-24')},
          games: {testLevel.number: newGame().state},
        ),
      ),
      throwsA(anything),
    );
    final progress = await store.loadProgress([testLevel]);
    expect((progress.results.length, progress.games.length), (1, 1));
    expect(progress.winDays, isEmpty);
  });

  test('an export leaves out damaged games and unknown levels', () async {
    await store.saveGame(testLevel, newGame().state);
    expect((await store.loadProgress([])).games, isEmpty);
    await db.customStatement("UPDATE saved_games SET data = 'v1|oops'");
    expect((await store.loadProgress([testLevel])).games, isEmpty);
  });

  test('progress survives closing and reopening the file', () async {
    final folder = await Directory.systemTemp.createTemp('sudodoku_test');
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/progress.sqlite');

    final first = AppDatabase(NativeDatabase(file));
    final game = newGame()
      ..toggleNote(3, 6)
      ..enterDigit(2, 1)
      ..addTime(const Duration(seconds: 42));
    await DriftProgressStore(first).saveGame(testLevel, game.state);
    await first.close();

    final second = AppDatabase(NativeDatabase(file));
    addTearDown(second.close);
    final loaded = await DriftProgressStore(second).loadGame(testLevel);
    expect(encodeGame(loaded!), encodeGame(game.state));
  });
}
