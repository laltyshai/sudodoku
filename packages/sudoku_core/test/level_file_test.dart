import 'package:sudoku_core/sudoku_core.dart';
import 'package:test/test.dart';

import 'known_puzzles.dart';

void main() {
  test('levels survive being written and read', () {
    final text = encodeLevels([
      Level(
        number: 12,
        difficulty: Difficulty.hard,
        givens: classic,
        solution: Grid.parse(classicSolution),
      ),
    ]);
    expect(text, '12 hard $classic $classicSolution\n');
    final level = decodeLevels(text).single;
    expect((level.number, level.difficulty), (12, Difficulty.hard));
    expect(level.givens, classic);
    expect(level.solution.toString(), classicSolution);
  });

  test('rejects damaged lines', () {
    expect(() => decodeLevels('1 easy 123'), throwsFormatException);
    expect(
      () => decodeLevels('1 silly $classic $classicSolution'),
      throwsFormatException,
    );
  });
}
