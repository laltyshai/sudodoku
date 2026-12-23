import 'package:sudoku_core/src/techniques.dart';
import 'package:sudoku_core/sudoku_core.dart';
import 'package:test/test.dart';

const seedsPerDifficulty = 25;

void main() {
  for (final difficulty in Difficulty.values) {
    group(difficulty.name, () {
      late final List<Puzzle> puzzles;
      setUpAll(() {
        puzzles = [
          for (var seed = 1; seed <= seedsPerDifficulty; seed++)
            generatePuzzle(seed: seed, difficulty: difficulty),
        ];
      });

      test('has one solution, confirmed by the independent solver', () {
        for (final puzzle in puzzles) {
          expect(Solver.countSolutions(puzzle.givens), 1);
          expect(Solver.solve(puzzle.givens), puzzle.solution);
        }
      });

      test('has the requested difficulty', () {
        for (final puzzle in puzzles) {
          expect(grade(puzzle.givens)!.difficulty, difficulty);
        }
      });

      test('really needs its hardest technique', () {
        for (final puzzle in puzzles) {
          final hardest = puzzle.grade.hardest;
          if (hardest == Technique.nakedSingle) continue;
          final easier = Technique.values[hardest.index - 1];
          expect(grade(puzzle.givens, limit: easier), isNull);
        }
      });

      test('no deduction ever contradicts the solution', () {
        for (final puzzle in puzzles) {
          _checkEveryDeduction(puzzle);
        }
      });

      test('clues are symmetric', () {
        for (final Puzzle(:givens) in puzzles) {
          for (var cell = 0; cell < 81; cell++) {
            expect(givens[cell] == 0, givens[80 - cell] == 0);
          }
        }
      });

      test('same seed repeats, different seeds differ', () {
        final again = generatePuzzle(seed: 1, difficulty: difficulty);
        expect(again.givens, puzzles.first.givens);
        expect({
          for (final p in puzzles) p.givens,
        }, hasLength(seedsPerDifficulty));
      });
    });
  }

  test('easy puzzles keep at least 34 clues', () {
    for (var seed = 1; seed <= seedsPerDifficulty; seed++) {
      final puzzle = generatePuzzle(seed: seed, difficulty: Difficulty.easy);
      expect(puzzle.givens.clueCount, greaterThanOrEqualTo(34));
    }
  });
}

/// Tries every technique at every stage of the solve, not just the simplest.
void _checkEveryDeduction(Puzzle puzzle) {
  final work = CandidateGrid(puzzle.givens);
  while (!work.isFull) {
    Step? simplest;
    for (final technique in Technique.values) {
      final step = work.find(technique);
      if (step == null) continue;
      simplest ??= step;
      if (step.cell != null) {
        expect(step.digit, puzzle.solution[step.cell!]);
      }
      step.eliminations.forEach((cell, mask) {
        final solutionBit = 1 << (puzzle.solution[cell] - 1);
        expect(mask & solutionBit, 0, reason: technique.name);
      });
    }
    work.apply(simplest!);
  }
}
