import 'dart:math';

import 'day.dart';
import 'game_state.dart';
import 'level_result.dart';

/// Everything a player has achieved: what an export holds.
class Progress {
  const Progress({
    this.results = const {},
    this.winDays = const {},
    this.games = const {},
  });

  /// Results by level number, for levels that were won or lost.
  final Map<int, LevelResult> results;

  final Set<Day> winDays;

  /// Unfinished games by level number.
  final Map<int, GameState> games;

  bool get isEmpty => results.isEmpty && winDays.isEmpty && games.isEmpty;

  int get completedLevels =>
      results.values.where((result) => result.isCompleted).length;

  /// This progress with [other] added to it. Nothing achieved in either is
  /// lost, and adding the same progress twice changes nothing more.
  Progress merge(Progress other) => Progress(
    results: {
      ...results,
      for (final MapEntry(:key, :value) in other.results.entries)
        key: _mergeResults(results[key], value),
    },
    winDays: {...winDays, ...other.winDays},
    games: {
      for (final MapEntry(:key, :value) in other.games.entries)
        if (_attempts(results[key]) <= _attempts(other.results[key]))
          key: value,
      // For a level unfinished in both, the game here is kept.
      ...games,
    },
  );
}

/// Finished attempts. With more of them here than in the other progress, its
/// unfinished game is most likely one that has been finished here since.
int _attempts(LevelResult? result) =>
    result == null ? 0 : result.wins + result.losses;

LevelResult _mergeResults(LevelResult? a, LevelResult b) => a == null
    ? b
    : LevelResult(
        // The two may share attempts, so adding them up could count twice.
        wins: max(a.wins, b.wins),
        losses: max(a.losses, b.losses),
        bestTime: _smaller(a.bestTime, b.bestTime),
        firstWonAt: _smaller(a.firstWonAt, b.firstWonAt),
      );

T? _smaller<T extends Comparable<Object?>>(T? a, T? b) {
  if (a == null) return b;
  if (b == null) return a;
  return a.compareTo(b) <= 0 ? a : b;
}
