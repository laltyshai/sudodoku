import 'dart:io';

import 'package:sudoku_core/sudoku_core.dart';

/// Writes a few levels of each difficulty to try out while the app is being
/// built. They are not the real levels, and may change at any time.
void main() {
  const perDifficulty = 10;
  final levels = [
    for (final difficulty in Difficulty.values)
      for (var i = 1; i <= perDifficulty; i++)
        _generate(difficulty.index * perDifficulty + i, difficulty),
  ];
  File('assets/draft_levels.txt').writeAsStringSync(encodeLevels(levels));
  stdout.writeln('Wrote ${levels.length} draft levels');
}

Level _generate(int number, Difficulty difficulty) {
  final puzzle = generatePuzzle(seed: number, difficulty: difficulty);
  return Level(
    number: number,
    difficulty: difficulty,
    givens: puzzle.givens,
    solution: puzzle.solution,
  );
}
