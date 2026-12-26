import 'package:sudoku_core/sudoku_core.dart';

/// Where progress is kept. The rest of the app only knows this interface.
abstract interface class ProgressStore {
  /// The unfinished game of [level], or null when there is none to continue.
  Future<GameState?> loadGame(Level level);

  /// Keeps [state] as the unfinished game of [level].
  Future<void> saveGame(Level level, GameState state);

  Future<void> deleteGame(Level level);

  /// Records a won or lost game and removes it from the unfinished ones, all
  /// or nothing. A win counts for the date that [at] shows.
  Future<void> finishGame(Level level, GameState state, {required DateTime at});

  /// The levels with an unfinished game.
  Future<Set<int>> loadSavedLevels();

  /// Results by level number, for levels that were won or lost.
  Future<Map<int, LevelResult>> loadResults();

  Future<Set<Day>> loadWinDays();

  /// All progress on [levels] at once, for an export.
  Future<Progress> loadProgress(List<Level> levels);

  /// Puts [progress] in place of everything that is stored, all or nothing.
  Future<void> replaceProgress(Progress progress);

  /// Permanently removes all results, unfinished games and win days.
  Future<void> clear();
}
