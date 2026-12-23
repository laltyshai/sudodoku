import 'geometry.dart';
import 'grid.dart';
import 'stable_random.dart';

/// Brute-force solver. Fast and complete, but says nothing about how a person
/// would solve the puzzle; see `grade` for that.
class Solver {
  const Solver._();

  /// A solution of [puzzle], or null when there is none.
  static Grid? solve(Grid puzzle) => _Search(puzzle).run(limit: 1).solution;

  /// Counts solutions, giving up once [limit] have been found.
  static int countSolutions(Grid puzzle, {int limit = 2}) =>
      _Search(puzzle).run(limit: limit).found;

  static bool hasUniqueSolution(Grid puzzle) => countSolutions(puzzle) == 1;

  /// A complete random grid.
  static Grid randomSolution(StableRandom random) => _Search(
    Grid(List.filled(cellCount, 0)),
    random: random,
  ).run(limit: 1).solution!;
}

class _Search {
  _Search(Grid puzzle, {this.random})
    : _cells = List.of(puzzle.cells),
      _valid = puzzle.isConsistent {
    if (!_valid) return;
    for (var cell = 0; cell < cellCount; cell++) {
      if (_cells[cell] != 0) _toggle(cell, 1 << (_cells[cell] - 1));
    }
  }

  final StableRandom? random;
  final List<int> _cells;
  final bool _valid;
  final _rowUsed = List.filled(9, 0);
  final _colUsed = List.filled(9, 0);
  final _boxUsed = List.filled(9, 0);

  int found = 0;
  Grid? solution;

  _Search run({required int limit}) {
    if (limit < 1) throw RangeError.range(limit, 1, null, 'limit');
    if (_valid) _search(limit);
    return this;
  }

  void _toggle(int cell, int bit) {
    _rowUsed[rowOf(cell)] ^= bit;
    _colUsed[colOf(cell)] ^= bit;
    _boxUsed[boxOf(cell)] ^= bit;
  }

  void _search(int limit) {
    // Branch on the empty cell with the fewest options.
    var best = -1;
    var bestMask = 0;
    var bestCount = 10;
    for (var cell = 0; cell < cellCount && bestCount > 1; cell++) {
      if (_cells[cell] != 0) continue;
      final mask =
          allDigits &
          ~(_rowUsed[rowOf(cell)] |
              _colUsed[colOf(cell)] |
              _boxUsed[boxOf(cell)]);
      final count = bitCount[mask];
      if (count == 0) return;
      if (count < bestCount) {
        best = cell;
        bestMask = mask;
        bestCount = count;
      }
    }
    if (best == -1) {
      found++;
      solution ??= Grid(_cells);
      return;
    }

    final digits = [
      for (var digit = 1; digit <= 9; digit++)
        if (bestMask & 1 << (digit - 1) != 0) digit,
    ];
    random?.shuffle(digits);
    for (final digit in digits) {
      final bit = 1 << (digit - 1);
      _cells[best] = digit;
      _toggle(best, bit);
      _search(limit);
      _toggle(best, bit);
      _cells[best] = 0;
      if (found >= limit) return;
    }
  }
}
