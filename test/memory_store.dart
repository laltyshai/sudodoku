import 'package:sudodoku/data/progress_store.dart';
import 'package:sudodoku/data/settings_store.dart';
import 'package:sudoku_core/sudoku_core.dart';

/// Keeps everything in memory, with games as text like the real store.
class MemoryStore implements ProgressStore, SettingsStore {
  final games = <int, String>{};
  final results = <int, LevelResult>{};
  final winDays = <Day>{};
  final settings = <String, String>{};
  final finished = <(GameStatus, Duration, DateTime)>[];
  var saves = 0;
  var failing = false;

  @override
  Future<GameState?> loadGame(Level level) async =>
      switch (games[level.number]) {
        final text? => decodeGame(
          text,
          givens: level.givens,
          solution: level.solution,
        ),
        null => null,
      };

  @override
  Future<void> saveGame(Level level, GameState state) async {
    if (failing) throw StateError('disk full');
    saves++;
    games[level.number] = encodeGame(state);
  }

  @override
  Future<void> deleteGame(Level level) async => games.remove(level.number);

  @override
  Future<void> finishGame(
    Level level,
    GameState state, {
    required DateTime at,
  }) async {
    finished.add((state.status, state.elapsed, at));
    final before = results[level.number] ?? const LevelResult();
    if (state.status == GameStatus.won) {
      results[level.number] = before.afterWin(state.elapsed, at);
      winDays.add(Day.of(at));
    } else {
      results[level.number] = before.afterLoss();
    }
    games.remove(level.number);
  }

  @override
  Future<Set<int>> loadSavedLevels() async => games.keys.toSet();

  @override
  Future<Map<int, LevelResult>> loadResults() async => Map.of(results);

  @override
  Future<Set<Day>> loadWinDays() async => Set.of(winDays);

  @override
  Future<Progress> loadProgress(List<Level> levels) async => Progress(
    results: Map.of(results),
    winDays: Set.of(winDays),
    games: {
      for (final level in levels)
        if (games.containsKey(level.number))
          level.number: (await loadGame(level))!,
    },
  );

  @override
  Future<void> replaceProgress(Progress progress) async {
    if (failing) throw StateError('disk full');
    await clear();
    results.addAll(progress.results);
    winDays.addAll(progress.winDays);
    progress.games.forEach((level, game) => games[level] = encodeGame(game));
  }

  @override
  Future<void> clear() async {
    games.clear();
    results.clear();
    winDays.clear();
  }

  @override
  Future<Map<String, String>> loadSettings() async => Map.of(settings);

  @override
  Future<void> saveSetting(String key, String value) async =>
      settings[key] = value;
}
