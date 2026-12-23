import 'difficulty.dart';
import 'geometry.dart';
import 'grader.dart';
import 'grid.dart';
import 'solver.dart';
import 'stable_random.dart';
import 'techniques.dart';

class Puzzle {
  const Puzzle({required this.givens, required this.grade});

  final Grid givens;
  final Grade grade;

  Grid get solution => grade.solution;
  Difficulty get difficulty => grade.difficulty;
}

/// Creates a puzzle of exactly [difficulty]; the same [seed] always gives the
/// same puzzle.
///
/// Changing anything here changes what seeds produce. That is safe for
/// published levels, because they ship as files and are never regenerated.
Puzzle generatePuzzle({required int seed, required Difficulty difficulty}) {
  final random = StableRandom(seed);
  final limit = Technique.values.lastWhere((t) => t.difficulty == difficulty);
  while (true) {
    final puzzle = _attempt(random, limit, _minClues(difficulty, random));
    if (puzzle.difficulty == difficulty) return puzzle;
  }
}

/// Easy puzzles keep extra clues so they stay relaxed. The others are thinned
/// out as far as their techniques allow.
int _minClues(Difficulty difficulty, StableRandom random) =>
    difficulty == Difficulty.easy ? 34 + random.nextInt(7) : 0;

/// Empties a full grid, in pairs that keep it symmetric under a half turn,
/// for as long as techniques up to [limit] can still solve it.
Puzzle _attempt(StableRandom random, Technique limit, int minClues) {
  final cells = List.of(Solver.randomSolution(random).cells);
  var givens = Grid(cells);
  var result = grade(givens)!;
  var clues = cellCount;

  final order = [for (var i = 0; i <= cellCount ~/ 2; i++) i];
  random.shuffle(order);
  for (final cell in order) {
    final mirror = cellCount - 1 - cell;
    final removed = cell == mirror ? 1 : 2;
    if (clues - removed < minClues) continue;
    final (digit, mirrorDigit) = (cells[cell], cells[mirror]);
    cells[cell] = cells[mirror] = 0;
    final candidate = Grid(cells);
    final candidateGrade = grade(candidate, limit: limit);
    if (candidateGrade == null) {
      cells[cell] = digit;
      cells[mirror] = mirrorDigit;
    } else {
      givens = candidate;
      result = candidateGrade;
      clues -= removed;
    }
  }
  return Puzzle(givens: givens, grade: result);
}
