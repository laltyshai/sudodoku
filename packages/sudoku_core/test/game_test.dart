import 'package:sudoku_core/sudoku_core.dart';
import 'package:test/test.dart';

import 'known_puzzles.dart';

// In the classic puzzle, row 0 is 5 3 . . 7 . . . . and solves to 534678912.
// Cell 2 must be 4, cell 3 must be 6 and cell 11 (row 1, col 2) must be 2.
final solution = Grid.parse(classicSolution);

Game newGame() => Game(givens: classic, solution: solution);

/// A game with every cell solved except [open].
Game almostDone({int open = 2}) {
  final game = newGame();
  for (var cell = 0; cell < 81; cell++) {
    if (cell != open) game.enterDigit(cell, solution[cell]);
  }
  return game;
}

void loseBy(Game game) {
  for (final digit in [1, 2, 8]) {
    game.enterDigit(2, digit);
  }
}

void main() {
  test('starts clean', () {
    final state = newGame().state;
    expect(state.digits, classic.cells);
    expect(state.status, GameStatus.playing);
    expect((state.mistakes, state.hintsLeft), (0, 3));
    expect(state.elapsed, Duration.zero);
    expect((state.canUndo, state.canRedo), (false, false));
  });

  test('refuses a solution that does not belong to the clues', () {
    expect(() => Game(givens: classic, solution: classic), throwsArgumentError);
    expect(
      () => Game(givens: classic, solution: Grid.parse(beyondLogicSolution)),
      throwsArgumentError,
    );
  });

  test('rejects cells and digits that do not exist', () {
    final game = newGame();
    expect(() => game.enterDigit(81, 1), throwsRangeError);
    expect(() => game.enterDigit(2, 0), throwsRangeError);
    expect(() => game.toggleNote(2, 10), throwsRangeError);
    expect(() => game.erase(-1), throwsRangeError);
  });

  group('digits', () {
    test('clues cannot be changed', () {
      final game = newGame();
      expect(game.enterDigit(0, 1), isFalse);
      expect(game.toggleNote(0, 1), isFalse);
      expect(game.erase(0), isFalse);
      expect(game.hint(0), isFalse);
      expect(game.state.mistakes, 0);
    });

    test('a correct digit locks the cell', () {
      final game = newGame();
      expect(game.enterDigit(2, 4), isTrue);
      expect(game.state.isCorrect(2), isTrue);
      expect(game.enterDigit(2, 1), isFalse);
      expect(game.erase(2), isFalse);
      expect(game.toggleNote(2, 1), isFalse);
      expect(game.hint(2), isFalse);
      expect((game.state.mistakes, game.state.hintsUsed), (0, 0));
    });

    test('a wrong digit stays visible and can be replaced', () {
      final game = newGame();
      expect(game.enterDigit(2, 1), isTrue);
      expect(game.state.digits[2], 1);
      expect(game.state.isWrong(2), isTrue);
      expect(game.state.mistakes, 1);
      expect(game.enterDigit(2, 4), isTrue);
      expect(game.state.isWrong(2), isFalse);
      expect(game.state.mistakes, 1);
    });

    test('the same wrong digit in the same cell counts once', () {
      final game = newGame()..enterDigit(2, 1);
      expect(game.enterDigit(2, 1), isFalse);
      game
        ..erase(2)
        ..enterDigit(2, 1);
      expect(game.state.isWrong(2), isTrue);
      expect(game.state.mistakes, 1);
      game.enterDigit(3, 1);
      expect(game.state.mistakes, 2, reason: 'another cell does count');
    });

    test('remaining ignores wrong digits', () {
      final game = newGame();
      final before = game.state.remaining(4);
      game.enterDigit(3, 4);
      expect(game.state.remaining(4), before);
      game.enterDigit(2, 4);
      expect(game.state.remaining(4), before - 1);
    });
  });

  group('notes', () {
    test('toggle on and off', () {
      final game = newGame()..toggleNote(2, 1);
      expect(game.state.hasNote(2, 1), isTrue);
      game.toggleNote(2, 1);
      expect(game.state.hasNote(2, 1), isFalse);
    });

    test('a correct digit clears related notes, in one undo step', () {
      final game = newGame()
        ..toggleNote(2, 1) // the cell itself
        ..toggleNote(3, 4) // same row
        ..toggleNote(3, 6) // same row, another digit
        ..toggleNote(11, 4) // same box
        ..toggleNote(65, 4) // same column
        ..toggleNote(48, 4) // unrelated
        ..enterDigit(2, 4);
      final state = game.state;
      expect(state.notes[2], 0);
      expect(state.hasNote(3, 4), isFalse);
      expect(state.hasNote(3, 6), isTrue);
      expect(state.hasNote(11, 4), isFalse);
      expect(state.hasNote(65, 4), isFalse);
      expect(state.hasNote(48, 4), isTrue);

      game.undo();
      for (final (cell, digit) in [(2, 1), (3, 4), (3, 6), (11, 4), (65, 4)]) {
        expect(game.state.hasNote(cell, digit), isTrue);
      }
    });

    test('a wrong digit leaves all notes in place', () {
      final game = newGame()
        ..toggleNote(2, 4)
        ..toggleNote(3, 1)
        ..enterDigit(2, 1);
      expect(game.state.hasNote(3, 1), isTrue);
      expect(game.state.hasNote(2, 4), isFalse, reason: 'hidden by the digit');
      expect(game.toggleNote(2, 5), isFalse);
      game.erase(2);
      expect(game.state.hasNote(2, 4), isTrue);
    });
  });

  test('erase removes the digit first, then the notes', () {
    final game = newGame()
      ..toggleNote(2, 4)
      ..enterDigit(2, 1);
    expect(game.erase(2), isTrue);
    expect((game.state.digits[2], game.state.hasNote(2, 4)), (0, true));
    expect(game.erase(2), isTrue);
    expect(game.state.notes[2], 0);
    expect(game.erase(2), isFalse);
  });

  group('undo and redo', () {
    test('cover digits, notes and erasing', () {
      final game = newGame()
        ..toggleNote(2, 1)
        ..enterDigit(2, 9)
        ..erase(2)
        ..erase(2);
      expect(game.undo(), isTrue);
      expect(game.state.hasNote(2, 1), isTrue);
      game.undo();
      expect(game.state.digits[2], 9);
      game
        ..undo()
        ..undo();
      expect(game.state.digits, classic.cells);
      expect(game.undo(), isFalse);
      while (game.redo()) {}
      expect((game.state.digits[2], game.state.notes[2]), (0, 0));
      expect(game.state.undoStack, hasLength(4));
    });

    test('never refund or repeat a mistake', () {
      final game = newGame()..enterDigit(2, 1);
      game.undo();
      expect(game.state.mistakes, 1);
      game.redo();
      expect(game.state.mistakes, 1);
    });

    test('can take back a correct digit', () {
      final game = newGame()
        ..enterDigit(2, 4)
        ..undo();
      expect(game.state.digits[2], 0);
    });

    test('a new move drops the redo history', () {
      final game = newGame()
        ..enterDigit(2, 4)
        ..undo()
        ..toggleNote(3, 1);
      expect(game.state.canRedo, isFalse);
    });

    test('an ignored action keeps the redo history', () {
      final game = newGame()
        ..enterDigit(2, 4)
        ..undo()
        ..enterDigit(0, 1);
      expect(game.state.canRedo, isTrue);
    });
  });

  group('hints', () {
    test('fill the cell and run out after three', () {
      final game = newGame();
      for (final cell in [2, 3, 5]) {
        expect(game.hint(cell), isTrue);
        expect(game.state.isCorrect(cell), isTrue);
      }
      expect(game.state.hintsLeft, 0);
      expect(game.hint(6), isFalse);
      expect(game.state.digits[6], 0);
    });

    test('are not refunded by undo', () {
      final game = newGame()
        ..hint(2)
        ..undo();
      expect(game.state.digits[2], 0);
      expect(game.state.hintsUsed, 1);
    });

    test('replace a wrong digit and clear related notes', () {
      final game = newGame()
        ..enterDigit(2, 1)
        ..toggleNote(3, 4)
        ..hint(2);
      expect(game.state.isCorrect(2), isTrue);
      expect(game.state.hasNote(3, 4), isFalse);
    });
  });

  group('the end', () {
    test('the last correct digit wins', () {
      final game = almostDone();
      expect(game.state.status, GameStatus.playing);
      game.enterDigit(2, 4);
      expect(game.state.status, GameStatus.won);
    });

    test('a hint can win too', () {
      expect((almostDone()..hint(2)).state.status, GameStatus.won);
    });

    test('a full board with a wrong digit is not a win', () {
      final game = almostDone()..enterDigit(2, 1);
      expect(game.state.status, GameStatus.playing);
    });

    test('the third mistake loses', () {
      final game = newGame()
        ..enterDigit(2, 1)
        ..enterDigit(2, 2);
      expect(game.state.status, GameStatus.playing);
      game.enterDigit(2, 8);
      expect(game.state.status, GameStatus.lost);
      expect(game.state.digits[2], 8, reason: 'shows what went wrong');
    });

    test('nothing but restart works afterwards', () {
      for (final finish in [
        loseBy,
        (Game game) {
          for (var cell = 0; cell < 81; cell++) {
            game.enterDigit(cell, solution[cell]);
          }
        },
      ]) {
        final game = newGame()..toggleNote(3, 1);
        finish(game);
        final before = encodeGame(game.state);
        expect(game.undo(), isFalse);
        expect(game.redo(), isFalse);
        expect(game.enterDigit(3, 6), isFalse);
        expect(game.toggleNote(3, 2), isFalse);
        expect(game.erase(2), isFalse);
        expect(game.hint(3), isFalse);
        expect(game.addTime(const Duration(seconds: 1)), isFalse);
        expect(encodeGame(game.state), before);

        game.restart();
        expect(encodeGame(game.state), encodeGame(newGame().state));
      }
    });
  });

  test('restart clears everything mid-game', () {
    final game = newGame()
      ..toggleNote(3, 1)
      ..enterDigit(2, 1)
      ..hint(5)
      ..undo()
      ..addTime(const Duration(minutes: 2))
      ..restart();
    expect(encodeGame(game.state), encodeGame(newGame().state));
  });

  test('time adds up and is untouched by undo', () {
    final game = newGame()
      ..enterDigit(2, 4)
      ..addTime(const Duration(seconds: 5))
      ..addTime(const Duration(seconds: 7))
      ..undo();
    expect(game.state.elapsed, const Duration(seconds: 12));
    expect(
      () => game.addTime(const Duration(seconds: -1)),
      throwsArgumentError,
    );
  });

  test('is untouched until the first action, even if that is undone', () {
    final game = newGame()..addTime(const Duration(minutes: 1));
    expect(game.state.isUntouched, isTrue);
    game
      ..toggleNote(2, 1)
      ..undo();
    expect(game.state.isUntouched, isFalse);
    final loaded = decodeGame(
      encodeGame((newGame()..enterDigit(2, 4)).state, includeHistory: false),
      givens: classic,
      solution: solution,
    );
    expect(loaded.isUntouched, isFalse);
  });

  test('earlier states never change', () {
    final game = newGame();
    final before = game.state;
    game.enterDigit(2, 4);
    expect(before.digits[2], 0);
    expect(() => before.digits[2] = 4, throwsUnsupportedError);
  });
}
