import 'package:sudoku_core/src/techniques.dart';
import 'package:sudoku_core/sudoku_core.dart';
import 'package:test/test.dart';

int mask(List<int> digits) =>
    digits.fold(0, (mask, digit) => mask | 1 << (digit - 1));

int cellAt(int row, int col) => row * 9 + col;

/// An empty grid where each cell in [cells] has only the given candidates.
CandidateGrid withCandidates(Map<int, List<int>> cells) {
  final grid = CandidateGrid(Grid.parse('0' * 81));
  cells.forEach((cell, digits) => grid.candidates[cell] = mask(digits));
  return grid;
}

/// An empty grid where [digit] is ruled out in [cells].
CandidateGrid without(int digit, Iterable<int> cells) {
  final grid = CandidateGrid(Grid.parse('0' * 81));
  for (final cell in cells) {
    grid.candidates[cell] &= ~mask([digit]);
  }
  return grid;
}

void main() {
  test('nothing is found in an empty grid', () {
    final grid = CandidateGrid(Grid.parse('0' * 81));
    for (final technique in Technique.values) {
      expect(grid.find(technique), isNull, reason: technique.name);
    }
  });

  test('naked single', () {
    final step = withCandidates({
      40: [7],
    }).find(Technique.nakedSingle)!;
    expect((step.cell, step.digit), (40, 7));
  });

  test('hidden single', () {
    final step = without(4, [
      for (var col = 0; col < 9; col++)
        if (col != 5) cellAt(3, col),
    ]).find(Technique.hiddenSingle)!;
    expect((step.cell, step.digit), (cellAt(3, 5), 4));
  });

  test('locked candidates, from box to line', () {
    final step = without(1, [
      for (final row in [1, 2])
        for (var col = 0; col < 3; col++) cellAt(row, col),
    ]).find(Technique.lockedCandidates)!;
    expect(step.eliminations, {
      for (var col = 3; col < 9; col++) cellAt(0, col): mask([1]),
    });
  });

  test('locked candidates, from line to box', () {
    final step = without(1, [
      for (var col = 3; col < 9; col++) cellAt(0, col),
    ]).find(Technique.lockedCandidates)!;
    expect(step.eliminations, {
      for (final row in [1, 2])
        for (var col = 0; col < 3; col++) cellAt(row, col): mask([1]),
    });
  });

  test('naked pair', () {
    final step = withCandidates({
      0: [1, 2],
      8: [1, 2],
    }).find(Technique.nakedPair)!;
    expect(step.eliminations, {
      for (var cell = 1; cell < 8; cell++) cell: mask([1, 2]),
    });
  });

  test('naked triple, with no cell holding all three digits', () {
    final step = withCandidates({
      0: [1, 2],
      4: [2, 3],
      8: [1, 3],
    }).find(Technique.nakedTriple)!;
    expect(step.eliminations, {
      for (final cell in [1, 2, 3, 5, 6, 7]) cell: mask([1, 2, 3]),
    });
  });

  test('hidden pair', () {
    final others = [3, 4, 5, 6, 7, 8, 9];
    final step = withCandidates({
      for (var cell = 1; cell < 8; cell++) cell: others,
    }).find(Technique.hiddenPair)!;
    expect(step.eliminations, {0: mask(others), 8: mask(others)});
  });

  test('hidden triple, with no cell holding all three digits', () {
    final others = [4, 5, 6, 7, 8, 9];
    final step = withCandidates({
      for (var cell = 0; cell < 9; cell++) cell: others,
      0: [1, 2, ...others],
      4: [2, 3, ...others],
      8: [1, 3, ...others],
    }).find(Technique.hiddenTriple)!;
    expect(step.eliminations, {
      for (final cell in [0, 4, 8]) cell: mask(others),
    });
  });

  test('X-Wing', () {
    final step = without(5, [
      for (final row in [0, 4])
        for (var col = 0; col < 9; col++)
          if (col != 1 && col != 7) cellAt(row, col),
    ]).find(Technique.xWing)!;
    expect(step.eliminations, {
      for (final row in [1, 2, 3, 5, 6, 7, 8])
        for (final col in [1, 7]) cellAt(row, col): mask([5]),
    });
  });

  test('Swordfish, with two places in each row', () {
    const places = {
      0: [1, 4],
      4: [4, 7],
      8: [1, 7],
    };
    final step = without(5, [
      for (final MapEntry(key: row, value: open) in places.entries)
        for (var col = 0; col < 9; col++)
          if (!open.contains(col)) cellAt(row, col),
    ]).find(Technique.swordfish)!;
    expect(step.eliminations, {
      for (final row in [1, 2, 3, 5, 6, 7])
        for (final col in [1, 4, 7]) cellAt(row, col): mask([5]),
    });
  });

  test('XY-Wing', () {
    final step = withCandidates({
      cellAt(0, 0): [1, 2],
      cellAt(0, 4): [1, 3],
      cellAt(4, 0): [2, 3],
    }).find(Technique.xyWing)!;
    expect(step.eliminations, {
      cellAt(4, 4): mask([3]),
    });
  });

  test('XY-Wing needs the wings to share a third digit', () {
    final grid = withCandidates({
      cellAt(0, 0): [1, 2],
      cellAt(0, 4): [1, 3],
      cellAt(4, 0): [2, 4],
    });
    expect(grid.find(Technique.xyWing), isNull);
  });
}
