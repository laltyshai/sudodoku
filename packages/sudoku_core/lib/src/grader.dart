import 'difficulty.dart';
import 'grid.dart';
import 'techniques.dart';

/// How a person would solve a puzzle, always taking the simplest step.
class Grade {
  const Grade(this.solution, this.stepCounts);

  final Grid solution;

  /// How often each technique was used.
  final Map<Technique, int> stepCounts;

  /// The hardest technique the puzzle cannot be solved without.
  Technique get hardest => stepCounts.keys.fold(
    Technique.nakedSingle,
    (a, b) => b.index > a.index ? b : a,
  );

  Difficulty get difficulty => hardest.difficulty;
}

/// Solves [puzzle] with logic alone, using techniques up to [limit].
///
/// Returns null when that is not enough. A result therefore also proves that
/// the puzzle has exactly one solution and never needs a guess.
Grade? grade(Grid puzzle, {Technique limit = Technique.swordfish}) {
  final work = CandidateGrid(puzzle);
  final counts = <Technique, int>{};
  while (!work.isFull) {
    if (work.hasContradiction) return null;
    final step = _simplestStep(work, limit);
    if (step == null) return null;
    counts.update(step.technique, (n) => n + 1, ifAbsent: () => 1);
    work.apply(step);
  }
  return work.hasContradiction ? null : Grade(Grid(work.values), counts);
}

Step? _simplestStep(CandidateGrid work, Technique limit) {
  for (final technique in Technique.values) {
    if (technique.index > limit.index) break;
    final step = work.find(technique);
    if (step != null) return step;
  }
  return null;
}
