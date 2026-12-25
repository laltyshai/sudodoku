import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sudodoku/controllers/game_controller.dart';
import 'package:sudodoku/data/progress_store.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../test_level.dart';

/// Keeps everything in memory, as text like the real store.
class MemoryStore implements ProgressStore {
  final games = <int, String>{};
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
    games.remove(level.number);
  }

  @override
  Future<Map<int, LevelResult>> loadResults() async => {};

  @override
  Future<Set<Day>> loadWinDays() async => {};
}

const second = Duration(seconds: 1);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late MemoryStore store;

  setUp(() => store = MemoryStore());

  /// Runs [body] with a clock that only moves when told to.
  void withController(
    void Function(FakeAsync async, GameController controller) body, {
    DateTime? now,
  }) => fakeAsync((async) {
    late GameController controller;
    GameController.open(testLevel, store).then((c) => controller = c);
    async.flushMicrotasks();
    body(async, controller);
    async.flushMicrotasks();
    controller.dispose();
    async.flushMicrotasks();
    expect(async.pendingTimers, isEmpty);
  }, initialTime: now ?? DateTime(2026, 12, 23, 12));

  test('counts time while playing, but not while paused', () {
    withController((async, controller) {
      async.elapse(second * 5);
      expect(controller.elapsed.value, second * 5);
      controller.pause();
      expect(controller.isPaused, isTrue);
      async.elapse(const Duration(hours: 8));
      expect(controller.elapsed.value, second * 5);
      controller.resume();
      async.elapse(second * 2);
      expect(controller.elapsed.value, second * 7);
    });
  });

  test('ignores every action while paused', () {
    withController((async, controller) {
      controller.pause();
      expect(controller.enterDigit(2, 4), isFalse);
      expect(controller.toggleNote(2, 4), isFalse);
      expect(controller.hint(2), isFalse);
      expect(controller.undo(), isFalse);
      expect(controller.state.digits, testLevel.givens.cells);
    });
  });

  test('leaving the app pauses, and coming back waits for the player', () {
    withController((async, controller) {
      async.elapse(second * 3);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        binding.handleAppLifecycleStateChanged(state);
      }
      async.elapse(const Duration(minutes: 30));
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        binding.handleAppLifecycleStateChanged(state);
      }
      expect(controller.isPaused, isTrue);
      expect(controller.elapsed.value, second * 3);
    });
  });

  test('a killed app resumes with every move and nearly all the time', () {
    withController((async, controller) {
      controller
        ..toggleNote(3, 6)
        ..enterDigit(2, 1)
        ..enterDigit(2, 4);
      async.elapse(second * 25);
      final saved = store.games[testLevel.number]!;

      // No pause or dispose: the first controller is simply gone.
      late GameController next;
      GameController.open(testLevel, store).then((c) => next = c);
      async.flushMicrotasks();
      expect(encodeGame(next.state), saved);
      expect(next.state.digits, controller.state.digits);
      expect(next.state.mistakes, 1);
      expect(next.elapsed.value, second * 20);
      expect(next.undo(), isTrue);
      next.dispose();
    });
  });

  test('disposing saves the last seconds', () {
    withController((async, controller) => async.elapse(second * 4));
    expect(store.games[testLevel.number], contains('|4000|'));
  });

  test('just looking at a level for a moment writes nothing', () {
    withController((async, controller) {
      expect(controller.undo(), isFalse);
      expect(controller.enterDigit(0, 1), isFalse);
      async.flushMicrotasks();
      expect(store.saves, 0);
    });
  });

  test('a win counts for the day it happens, across midnight', () {
    withController(now: DateTime(2026, 12, 23, 23, 59, 58), (
      async,
      controller,
    ) {
      solveWith(controller.enterDigit, except: 2);
      async.elapse(second * 4);
      controller.enterDigit(2, 4);
      async
        ..flushMicrotasks()
        ..elapse(const Duration(minutes: 1));
      final (status, time, at) = store.finished.single;
      expect((status, time), (GameStatus.won, second * 4));
      expect('${Day.of(at)}', '2026-12-24');
      expect(controller.elapsed.value, second * 4, reason: 'clock stopped');
      expect(store.games, isEmpty);
    });
    expect(store.games, isEmpty, reason: 'dispose must not save it again');
  });

  test('the third mistake is recorded at once, and restart plays on', () {
    withController((async, controller) {
      async.elapse(second * 5);
      for (final digit in [1, 2, 8]) {
        controller.enterDigit(2, digit);
      }
      async.flushMicrotasks();
      expect(store.finished.single.$1, GameStatus.lost);
      expect(store.games, isEmpty);
      expect(controller.isPaused, isFalse);

      controller.restart();
      expect(controller.state.mistakes, 0);
      async.elapse(second * 2);
      expect(controller.elapsed.value, second * 2);
    });
  });

  test('restart also works from pause and forgets the saved game', () {
    withController((async, controller) {
      controller.enterDigit(2, 4);
      async.elapse(second * 5);
      controller
        ..pause()
        ..restart();
      async.flushMicrotasks();
      expect(store.games, isEmpty);
      expect(controller.isPaused, isFalse);
      expect(controller.elapsed.value, Duration.zero);
    });
  });

  test('only the clock ticks; the board is not told to redraw', () {
    withController((async, controller) {
      var redraws = 0;
      controller.addListener(() => redraws++);
      async.elapse(second * 9);
      expect(redraws, 0);
      controller.enterDigit(2, 4);
      expect(redraws, 1);
      controller.enterDigit(0, 1);
      expect(redraws, 1, reason: 'clues cannot change');
    });
  });

  test('a failed save is reported, and the next one still works', () {
    final reported = <Object>[];
    final original = FlutterError.onError;
    FlutterError.onError = (details) => reported.add(details.exception);
    addTearDown(() => FlutterError.onError = original);
    withController((async, controller) {
      store.failing = true;
      controller.enterDigit(2, 4);
      async.flushMicrotasks();
      expect(reported.single, isA<StateError>());
      store.failing = false;
      controller.enterDigit(3, 6);
      async.flushMicrotasks();
      expect(store.saves, 1);
    });
  });
}
