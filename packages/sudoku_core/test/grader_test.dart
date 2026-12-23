import 'package:sudoku_core/sudoku_core.dart';
import 'package:test/test.dart';

import 'known_puzzles.dart';

void main() {
  test('grades a singles-only puzzle as easy', () {
    final result = grade(classic)!;
    expect(result.difficulty, Difficulty.easy);
    expect(result.solution.toString(), classicSolution);
  });

  test('refuses puzzles that would need a guess', () {
    expect(grade(beyondLogic), isNull);
  });

  test('refuses puzzles without exactly one solution', () {
    final ambiguous = classicSolution.replaceAll(RegExp('[12]'), '0');
    expect(grade(Grid.parse(ambiguous)), isNull);
    expect(grade(Grid.parse('0' * 81)), isNull);
    expect(grade(Grid.parse('11${'0' * 79}')), isNull);
  });
}
