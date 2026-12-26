import 'package:drift/drift.dart';
import 'package:sudoku_core/sudoku_core.dart';

import 'database.dart';
import 'progress_store.dart';

class DriftProgressStore implements ProgressStore {
  DriftProgressStore(this._db);

  final AppDatabase _db;

  @override
  Future<GameState?> loadGame(Level level) async {
    final row = await (_db.select(
      _db.savedGames,
    )..where((t) => t.level.equals(level.number))).getSingleOrNull();
    return row == null ? null : _toGame(row, level);
  }

  static GameState? _toGame(SavedGame row, Level level) {
    try {
      return decodeGame(
        row.data,
        givens: level.givens,
        solution: level.solution,
      );
    } on FormatException {
      // A damaged save must not make the level unplayable: start it afresh.
      return null;
    }
  }

  @override
  Future<void> saveGame(Level level, GameState state) => _db
      .into(_db.savedGames)
      .insertOnConflictUpdate(
        SavedGamesCompanion.insert(
          level: Value(level.number),
          data: encodeGame(state),
        ),
      );

  @override
  Future<void> deleteGame(Level level) => (_db.delete(
    _db.savedGames,
  )..where((t) => t.level.equals(level.number))).go();

  @override
  Future<void> finishGame(
    Level level,
    GameState state, {
    required DateTime at,
  }) {
    if (state.isPlaying) {
      throw ArgumentError.value(state.status, 'state', 'is not finished');
    }
    final won = state.status == GameStatus.won;
    return _db.transaction(() async {
      final row = await (_db.select(
        _db.levelResults,
      )..where((t) => t.level.equals(level.number))).getSingleOrNull();
      final before = row == null ? const LevelResult() : _toResult(row);
      final after = won
          ? before.afterWin(state.elapsed, at)
          : before.afterLoss();
      await _db
          .into(_db.levelResults)
          .insertOnConflictUpdate(_toRow(level.number, after));
      if (won) {
        await _db
            .into(_db.winDays)
            .insertOnConflictUpdate(
              WinDaysCompanion.insert(day: Day.of(at).toString()),
            );
      }
      await deleteGame(level);
    });
  }

  @override
  Future<Set<int>> loadSavedLevels() async {
    final level = _db.savedGames.level;
    final query = _db.selectOnly(_db.savedGames)..addColumns([level]);
    return {for (final row in await query.get()) row.read(level)!};
  }

  @override
  Future<Progress> loadProgress(List<Level> levels) =>
      _db.transaction(() async {
        final byNumber = {for (final level in levels) level.number: level};
        final games = <int, GameState>{};
        for (final row in await _db.select(_db.savedGames).get()) {
          final level = byNumber[row.level];
          final game = level == null ? null : _toGame(row, level);
          if (game != null) games[row.level] = game;
        }
        return Progress(
          results: await loadResults(),
          winDays: await loadWinDays(),
          games: games,
        );
      });

  @override
  Future<void> replaceProgress(Progress progress) => _db.transaction(() async {
    await clear();
    await _db.batch((batch) {
      batch
        ..insertAll(_db.levelResults, [
          for (final MapEntry(:key, :value) in progress.results.entries)
            _toRow(key, value),
        ])
        ..insertAll(_db.winDays, [
          for (final day in progress.winDays)
            WinDaysCompanion.insert(day: '$day'),
        ])
        ..insertAll(_db.savedGames, [
          for (final MapEntry(:key, :value) in progress.games.entries)
            SavedGamesCompanion.insert(
              level: Value(key),
              data: encodeGame(value),
            ),
        ]);
    });
  });

  @override
  Future<void> clear() => _db.transaction(() async {
    await _db.delete(_db.savedGames).go();
    await _db.delete(_db.levelResults).go();
    await _db.delete(_db.winDays).go();
  });

  @override
  Future<Map<int, LevelResult>> loadResults() async => {
    for (final row in await _db.select(_db.levelResults).get())
      row.level: _toResult(row),
  };

  @override
  Future<Set<Day>> loadWinDays() async => {
    for (final row in await _db.select(_db.winDays).get()) Day.parse(row.day),
  };

  static LevelResultsCompanion _toRow(int level, LevelResult result) =>
      LevelResultsCompanion.insert(
        level: Value(level),
        wins: result.wins,
        losses: result.losses,
        bestTimeMs: Value(result.bestTime?.inMilliseconds),
        firstWonAtMs: Value(result.firstWonAt?.millisecondsSinceEpoch),
      );

  static LevelResult _toResult(LevelResultRow row) => LevelResult(
    wins: row.wins,
    losses: row.losses,
    bestTime: switch (row.bestTimeMs) {
      final ms? => Duration(milliseconds: ms),
      null => null,
    },
    firstWonAt: switch (row.firstWonAtMs) {
      final ms? => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
      null => null,
    },
  );
}
