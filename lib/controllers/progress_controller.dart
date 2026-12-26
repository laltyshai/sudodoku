import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:sudoku_core/sudoku_core.dart' as core;
import 'package:sudoku_core/sudoku_core.dart' hide isUnlocked;

import '../data/progress_store.dart';

/// Progress over all levels, as last read from the [ProgressStore].
class ProgressController extends ChangeNotifier {
  ProgressController._(this.levels, this._store) {
    // The day may have changed while the app was in the background.
    _lifecycle = AppLifecycleListener(onShow: notifyListeners);
  }

  static Future<ProgressController> load(
    List<Level> levels,
    ProgressStore store,
  ) async {
    final controller = ProgressController._(levels, store);
    await controller.refresh();
    return controller;
  }

  final List<Level> levels;
  final ProgressStore _store;
  late final AppLifecycleListener _lifecycle;

  Map<int, LevelResult> _results = const {};
  Set<int> _completed = const {};
  Set<int> _savedLevels = const {};
  Set<Day> _winDays = const {};

  Future<void> refresh() async {
    final results = await _store.loadResults();
    final savedLevels = await _store.loadSavedLevels();
    final winDays = await _store.loadWinDays();
    _results = results;
    _completed = {
      for (final MapEntry(:key, :value) in results.entries)
        if (value.isCompleted) key,
    };
    _savedLevels = savedLevels;
    _winDays = winDays;
    notifyListeners();
  }

  /// Permanently removes all progress.
  Future<void> reset() async {
    await _store.clear();
    await refresh();
  }

  LevelResult resultOf(int level) => _results[level] ?? const LevelResult();
  bool isCompleted(int level) => _completed.contains(level);
  bool isInProgress(int level) => _savedLevels.contains(level);
  bool isUnlocked(int level) => core.isUnlocked(level, _completed);

  /// The first level that is not completed yet, or null when all are.
  Level? get nextLevel =>
      levels.where((level) => !isCompleted(level.number)).firstOrNull;

  /// The level that comes after [level], or null at the end.
  Level? levelAfter(Level level) =>
      level.number < levels.length ? levels[level.number] : null;

  Streak get streak => Streak.of(_winDays, today: Day.of(clock.now()));

  int get wins => _results.values.fold(0, (sum, r) => sum + r.wins);
  int get losses => _results.values.fold(0, (sum, r) => sum + r.losses);

  DifficultyStats statsOf(Difficulty difficulty) {
    var total = 0;
    var completed = 0;
    Duration? fastest;
    for (final level in levels) {
      if (level.difficulty != difficulty) continue;
      total++;
      final time = resultOf(level.number).bestTime;
      if (time == null) continue;
      completed++;
      if (fastest == null || time < fastest) fastest = time;
    }
    return (total: total, completed: completed, fastest: fastest);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }
}

typedef DifficultyStats = ({int total, int completed, Duration? fastest});
