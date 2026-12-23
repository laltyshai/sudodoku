import 'package:sudoku_core/sudoku_core.dart';
import 'package:test/test.dart';

import 'known_puzzles.dart';

void main() {
  test('solves known puzzles', () {
    expect(Solver.solve(classic).toString(), classicSolution);
    expect(Solver.solve(beyondLogic).toString(), beyondLogicSolution);
  });

  test('tells unique, ambiguous and impossible puzzles apart', () {
    expect(Solver.hasUniqueSolution(classic), isTrue);
    expect(Solver.countSolutions(Grid.parse('0' * 81), limit: 5), 5);

    // Swapping two digits everywhere gives a second solution once both are
    // cleared from the grid.
    final cleared = classicSolution.replaceAll(RegExp('[12]'), '0');
    expect(Solver.hasUniqueSolution(Grid.parse(cleared)), isFalse);

    // Cell 0 can be nothing: its row holds 1-8 and its column holds 9.
    final stuck = Grid.parse('012345678${'0' * 63}900000000');
    expect(Solver.countSolutions(stuck), 0);
    expect(Solver.solve(stuck), isNull);

    final repeated = Grid.parse('11${'0' * 79}');
    expect(Solver.countSolutions(repeated), 0);
  });

  test('random solutions are complete and vary', () {
    final grids = {
      for (var seed = 0; seed < 20; seed++)
        Solver.randomSolution(StableRandom(seed)),
    };
    expect(grids, hasLength(20));
    expect(grids.every((grid) => grid.isSolved), isTrue);
  });
}
