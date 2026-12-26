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
    if (row == null) return null;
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
          .insertOnConflictUpdate(
            LevelResultsCompanion.insert(
              level: Value(level.number),
              wins: after.wins,
              losses: after.losses,
              bestTimeMs: Value(after.bestTime?.inMilliseconds),
              firstWonAtMs: Value(after.firstWonAt?.millisecondsSinceEpoch),
            ),
          );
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
