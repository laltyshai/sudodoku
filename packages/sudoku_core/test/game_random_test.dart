import 'package:sudoku_core/sudoku_core.dart';
import 'package:test/test.dart';

const games = 60;
const movesPerGame = 150;

typedef Board = ({String digits, String notes});

Board boardOf(GameState state) =>
    (digits: state.digits.join(), notes: state.notes.join(','));

/// Plays at random next to a deliberately naive model: a list of every board
/// seen, with undo and redo as steps back and forth through it.
void main() {
  test('random play never breaks the game', () {
    final random = StableRandom(2026);
    final endings = <GameStatus, int>{};
    var totalMoves = 0;

    for (var seed = 1; seed <= games; seed++) {
      final difficulty = seed.isEven ? Difficulty.easy : Difficulty.expert;
      final puzzle = generatePuzzle(seed: seed, difficulty: difficulty);
      final game = Game(givens: puzzle.givens, solution: puzzle.solution);
      final boards = [boardOf(game.state)];
      var at = 0;
      final tried = <(int, int)>{};
      var hints = 0;

      for (var i = 0; i < movesPerGame && game.state.isPlaying; i++) {
        final before = game.state;
        final cell = random.nextInt(81);
        final digit = random.nextInt(9) + 1;
        final roll = random.nextInt(200);
        var isNewBoard = false;
        if (roll < 100) {
          isNewBoard = game.enterDigit(cell, puzzle.solution[cell]);
        } else if (roll < 103) {
          isNewBoard = game.enterDigit(cell, digit);
          if (isNewBoard && digit != puzzle.solution[cell]) {
            tried.add((cell, digit));
          }
        } else if (roll < 150) {
          isNewBoard = game.toggleNote(cell, digit);
        } else if (roll < 165) {
          isNewBoard = game.erase(cell);
        } else if (roll < 167) {
          isNewBoard = game.hint(cell);
          if (isNewBoard) hints++;
        } else if (roll < 187) {
          expect(game.undo(), at > 0);
          if (at > 0) at--;
        } else {
          expect(game.redo(), at < boards.length - 1);
          if (at < boards.length - 1) at++;
        }
        if (isNewBoard) {
          boards
            ..removeRange(at + 1, boards.length)
            ..add(boardOf(game.state));
          at++;
        }
        totalMoves++;

        final state = game.state;
        expect(boardOf(state), boards[at]);
        expect(state.mistakes, tried.length);
        expect(state.hintsUsed, hints);
        for (var c = 0; c < 81; c++) {
          if (before.isGiven(c)) expect(state.digits[c], puzzle.givens[c]);
        }
        final text = encodeGame(state);
        final loaded = decodeGame(
          text,
          givens: puzzle.givens,
          solution: puzzle.solution,
        );
        expect(encodeGame(loaded), text);
        expect(loaded.status, state.status);
      }

      endings.update(game.state.status, (n) => n + 1, ifAbsent: () => 1);
      if (game.state.isPlaying) {
        while (game.undo()) {}
        expect(boardOf(game.state), boards.first);
      }
    }
    printOnFailure('$totalMoves moves, $endings');
    expect(totalMoves, greaterThan(5000));
    expect(endings[GameStatus.playing], greaterThan(0));
    expect(endings[GameStatus.lost], greaterThan(0));
  });
}
