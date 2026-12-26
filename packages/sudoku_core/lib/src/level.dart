import 'difficulty.dart';
import 'grid.dart';

/// One numbered level.
class Level {
  const Level({
    required this.number,
    required this.difficulty,
    required this.givens,
    required this.solution,
  });

  /// Counts from 1.
  final int number;
  final Difficulty difficulty;
  final Grid givens;
  final Grid solution;
}

/// Whether [level] can be played, given which levels are [completed].
/// Finishing a level opens the next; finished levels stay open.
bool isUnlocked(int level, Set<int> completed) =>
    level == 1 || completed.contains(level) || completed.contains(level - 1);
