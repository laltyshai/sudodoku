import 'package:sudoku_core/sudoku_core.dart';
import 'package:test/test.dart';

import 'known_puzzles.dart';

final solution = Grid.parse(classicSolution);

Game playedGame() => Game(givens: classic, solution: solution)
  ..toggleNote(2, 1)
  ..toggleNote(3, 9)
  ..enterDigit(3, 1)
  ..enterDigit(2, 4)
  ..hint(5)
  ..addTime(const Duration(milliseconds: 61234))
  ..undo();

GameState load(String text) =>
    decodeGame(text, givens: classic, solution: solution);

/// The saved text with one of its fields replaced.
String withField(int index, String value) {
  final fields = encodeGame(playedGame().state).split('|');
  fields[index] = value;
  return fields.join('|');
}

Matcher failsWith(String problem) => throwsA(
  isA<FormatException>().having((e) => e.message, 'message', contains(problem)),
);

void main() {
  test('format is frozen, so old saves stay readable', () {
    final game = Game(givens: classic, solution: solution)
      ..toggleNote(2, 9)
      ..enterDigit(2, 1)
      ..undo()
      ..addTime(const Duration(seconds: 1));
    final empty = '00' * 81;
    expect(
      encodeGame(game.state),
      'v1|$classic|$classic|${empty.replaceRange(4, 6, '74')}|'
      '${empty.replaceRange(4, 6, '01')}|0|1000|0200'
      '0074|02017474',
    );
  });

  test('restores everything, including undo and redo', () {
    final original = playedGame();
    final restored = Game.resume(load(encodeGame(original.state)));
    expect(encodeGame(restored.state), encodeGame(original.state));
    expect(restored.state.mistakes, 1);
    expect(restored.state.hintsUsed, 1);
    expect(restored.state.elapsed, const Duration(milliseconds: 61234));
    expect(restored.redo(), isTrue);
    expect(restored.state.isCorrect(5), isTrue);
    while (restored.undo()) {}
    expect(restored.state.digits, classic.cells);
  });

  test('can leave out the history, and play goes on from there', () {
    final text = encodeGame(playedGame().state, includeHistory: false);
    final game = Game.resume(load(text));
    expect(game.state.digits, playedGame().state.digits);
    expect((game.state.canUndo, game.state.canRedo), (false, false));
    game.enterDigit(6, 9);
    expect(encodeGame(load(encodeGame(game.state))), encodeGame(game.state));
  });

  test('fits in a CSV field', () {
    expect(encodeGame(playedGame().state), matches(RegExp(r'^[a-z0-9|.]+$')));
  });

  test('a lost game stays lost', () {
    final game = Game(givens: classic, solution: solution)
      ..enterDigit(2, 1)
      ..enterDigit(2, 2)
      ..enterDigit(2, 8);
    expect(load(encodeGame(game.state)).status, GameStatus.lost);
  });

  group('rejects', () {
    final empty = '00' * 81;

    test('text that is not a save', () {
      expect(() => load(''), failsWith('version'));
      expect(() => load('v2|x'), failsWith('version'));
      expect(() => load('v1|x'), failsWith('fields'));
    });

    test('a save cut off anywhere', () {
      final text = encodeGame(playedGame().state);
      final redoStart = text.lastIndexOf('|') + 1;
      for (var length = 0; length < redoStart; length++) {
        expect(() => load(text.substring(0, length)), throwsFormatException);
      }
    });

    test('a save of another level', () {
      expect(
        () => decodeGame(
          encodeGame(playedGame().state),
          givens: beyondLogic,
          solution: Grid.parse(beyondLogicSolution),
        ),
        failsWith('another level'),
      );
    });

    test('damaged fields', () {
      expect(() => load(withField(2, '12')), failsWith('bad digits'));
      expect(() => load(withField(3, 'zz' * 81)), failsWith('out of range'));
      expect(() => load(withField(3, '-1' * 81)), failsWith('bad cell data'));
      expect(() => load(withField(5, '4')), failsWith('too many hints'));
      expect(() => load(withField(6, '-5')), failsWith('bad time'));
      expect(() => load(withField(7, '0204')), failsWith('bad move'));
    });

    test('games the rules could not have produced', () {
      expect(
        () => load(withField(2, '1${classic.toString().substring(1)}')),
        failsWith('clue changed'),
      );
      expect(() => load(withField(4, empty)), failsWith('uncounted mistake'));
      expect(
        () => load(withField(4, empty.replaceRange(4, 6, '08'))),
        failsWith('marked as wrong'),
      );
      expect(
        () => load(withField(4, empty.replaceRange(4, 8, '7373'))),
        failsWith('too many mistakes'),
      );
      expect(
        () => load(withField(3, empty.replaceRange(0, 2, '01'))),
        failsWith('solved cell'),
      );
      expect(
        () => load(withField(7, '06090000')),
        failsWith('history does not match'),
      );
    });
  });
}
