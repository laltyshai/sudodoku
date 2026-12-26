import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../data/progress_store.dart';

/// Runs one level for a screen: passes actions to the [Game], measures active
/// time and saves after every change.
///
/// Listeners hear about the board, the status and pausing. The clock has its
/// own [elapsed] listenable, so a ticking timer need not redraw the board.
class GameController extends ChangeNotifier {
  GameController._(this.level, this._store, this._game)
    : _elapsed = ValueNotifier(_game.state.elapsed) {
    _lifecycle = AppLifecycleListener(onHide: pause);
    _startClock();
  }

  /// Opens [level], continuing its unfinished game if there is one.
  static Future<GameController> open(Level level, ProgressStore store) async {
    final saved = await store.loadGame(level);
    return GameController._(
      level,
      store,
      saved == null
          ? Game(givens: level.givens, solution: level.solution)
          : Game.resume(saved),
    );
  }

  /// Time is also saved this often without any move, so at most this much is
  /// lost when the app is killed.
  static const timeSaveInterval = Duration(seconds: 10);

  final Level level;
  final ProgressStore _store;
  final Game _game;
  final ValueNotifier<Duration> _elapsed;
  final Stopwatch _stopwatch = clock.stopwatch();
  late final AppLifecycleListener _lifecycle;
  Timer? _ticker;
  Duration _unsavedTime = Duration.zero;
  Future<void> _writes = Future.value();

  GameState get state => _game.state;
  ValueListenable<Duration> get elapsed => _elapsed;

  /// While paused, the board should be hidden and actions do nothing.
  bool get isPaused => state.isPlaying && !_stopwatch.isRunning;

  bool enterDigit(int cell, int digit) =>
      _act(() => _game.enterDigit(cell, digit));
  bool toggleNote(int cell, int digit) =>
      _act(() => _game.toggleNote(cell, digit));
  bool erase(int cell) => _act(() => _game.erase(cell));
  bool hint(int cell) => _act(() => _game.hint(cell));
  bool undo() => _act(_game.undo);
  bool redo() => _act(_game.redo);

  /// Starts the level over. Results of earlier attempts are kept.
  void restart() {
    _game.restart();
    _stopwatch.reset();
    _unsavedTime = Duration.zero;
    _elapsed.value = Duration.zero;
    _write(() => _store.deleteGame(level));
    _startClock();
    notifyListeners();
  }

  /// Stops the clock. Also happens by itself when the app is hidden.
  void pause() {
    if (!_stopwatch.isRunning) return;
    _stopClock();
    _save();
    notifyListeners();
  }

  void resume() {
    if (!isPaused) return;
    _startClock();
    notifyListeners();
  }

  /// Completes when everything so far has been written.
  Future<void> flush() => _writes;

  @override
  void dispose() {
    if (_stopwatch.isRunning) {
      _stopClock();
      _save();
    }
    _lifecycle.dispose();
    _elapsed.dispose();
    super.dispose();
  }

  bool _act(bool Function() action) {
    if (isPaused) return false;
    _collectTime();
    if (!action()) return false;
    if (state.isPlaying) {
      _save();
    } else {
      _stopClock();
      final (finished, at) = (state, clock.now());
      _write(() => _store.finishGame(level, finished, at: at));
    }
    notifyListeners();
    return true;
  }

  void _startClock() {
    if (!state.isPlaying) return;
    _stopwatch.start();
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      _collectTime();
      if (_unsavedTime >= timeSaveInterval) _save();
    });
  }

  void _stopClock() {
    _collectTime();
    _stopwatch.stop();
    _ticker?.cancel();
    _ticker = null;
  }

  /// Moves the time measured since the last call into the game.
  void _collectTime() {
    final time = _stopwatch.elapsed;
    _stopwatch.reset();
    if (_game.addTime(time)) _unsavedTime += time;
    _elapsed.value = state.elapsed;
  }

  void _save() {
    // A quick look at a level does not make it an unfinished game.
    if (state.isUntouched && state.elapsed < timeSaveInterval) return;
    _unsavedTime = Duration.zero;
    final current = state;
    _write(() => _store.saveGame(level, current));
  }

  /// Queues a write, so that writes always happen in the order they were made.
  void _write(Future<void> Function() write) {
    _writes = _writes.then((_) => write()).catchError((
      Object error,
      StackTrace stack,
    ) {
      // Playing on is better than crashing; the next move saves again.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'sudodoku',
          context: ErrorDescription('while saving progress'),
        ),
      );
    });
  }
}
