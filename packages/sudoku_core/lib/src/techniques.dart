import 'dart:typed_data';

import 'difficulty.dart';
import 'geometry.dart';
import 'grid.dart';

/// Human solving techniques, from simplest to hardest.
enum Technique {
  nakedSingle(Difficulty.easy),
  hiddenSingle(Difficulty.easy),
  lockedCandidates(Difficulty.medium),
  nakedPair(Difficulty.medium),
  hiddenPair(Difficulty.medium),
  nakedTriple(Difficulty.hard),
  hiddenTriple(Difficulty.hard),
  xWing(Difficulty.hard),
  xyWing(Difficulty.expert),
  swordfish(Difficulty.expert);

  const Technique(this.difficulty);

  final Difficulty difficulty;
}

/// One deduction: either a digit to place or candidates to rule out.
class Step {
  const Step.place(this.technique, int this.cell, int this.digit)
    : eliminations = const {};

  const Step.eliminate(this.technique, this.eliminations)
    : cell = null,
      digit = null;

  final Technique technique;
  final int? cell;
  final int? digit;

  /// Candidates to remove, as cell -> bit mask of digits.
  final Map<int, int> eliminations;
}

/// A puzzle being solved, with the digits still possible in each empty cell.
class CandidateGrid {
  CandidateGrid(Grid puzzle)
    : values = Uint8List(cellCount),
      candidates = Uint16List(cellCount)..fillRange(0, cellCount, allDigits) {
    for (var cell = 0; cell < cellCount; cell++) {
      if (puzzle[cell] != 0) place(cell, puzzle[cell]);
    }
  }

  final Uint8List values;

  /// Bit mask per cell; 0 for filled cells.
  final Uint16List candidates;

  int _filled = 0;

  /// Set when the rules are broken or an empty cell has nothing left.
  bool hasContradiction = false;

  bool get isFull => _filled == cellCount;

  void place(int cell, int digit) {
    final bit = 1 << (digit - 1);
    if (values[cell] != 0 || candidates[cell] & bit == 0) {
      hasContradiction = true;
      return;
    }
    values[cell] = digit;
    candidates[cell] = 0;
    _filled++;
    for (final peer in peers[cell]) {
      if (values[peer] == 0) _remove(peer, bit);
    }
  }

  void apply(Step step) {
    final cell = step.cell;
    if (cell != null) place(cell, step.digit!);
    step.eliminations.forEach(_remove);
  }

  void _remove(int cell, int mask) {
    candidates[cell] &= ~mask;
    if (candidates[cell] == 0) hasContradiction = true;
  }

  /// The next useful step using [technique], or null when it finds nothing.
  Step? find(Technique technique) => switch (technique) {
    Technique.nakedSingle => _nakedSingle(),
    Technique.hiddenSingle => _hiddenSingle(),
    Technique.lockedCandidates => _lockedCandidates(),
    Technique.nakedPair => _nakedSubset(2, technique),
    Technique.hiddenPair => _hiddenSubset(2, technique),
    Technique.nakedTriple => _nakedSubset(3, technique),
    Technique.hiddenTriple => _hiddenSubset(3, technique),
    Technique.xWing => _fish(2, technique),
    Technique.swordfish => _fish(3, technique),
    Technique.xyWing => _xyWing(),
  };

  Step? _nakedSingle() {
    for (var cell = 0; cell < cellCount; cell++) {
      if (bitCount[candidates[cell]] == 1) {
        return Step.place(
          Technique.nakedSingle,
          cell,
          candidates[cell].bitLength,
        );
      }
    }
    return null;
  }

  Step? _hiddenSingle() {
    for (final unit in units) {
      var once = 0;
      var more = 0;
      for (final cell in unit) {
        more |= once & candidates[cell];
        once |= candidates[cell];
      }
      final single = once & ~more;
      if (single == 0) continue;
      for (final cell in unit) {
        final bits = candidates[cell] & single;
        if (bits != 0) {
          return Step.place(
            Technique.hiddenSingle,
            cell,
            (bits & -bits).bitLength,
          );
        }
      }
    }
    return null;
  }

  /// A digit that a unit can only hold where it overlaps a second unit is
  /// ruled out in the rest of that second unit.
  Step? _lockedCandidates() {
    for (final box in boxes) {
      for (final line in [
        for (var i = 0; i < 3; i++) rows[rowOf(box.first) + i],
        for (var i = 0; i < 3; i++) cols[colOf(box.first) + i],
      ]) {
        var overlap = 0;
        var boxRest = 0;
        var lineRest = 0;
        for (final cell in box) {
          if (line.contains(cell)) {
            overlap |= candidates[cell];
          } else {
            boxRest |= candidates[cell];
          }
        }
        for (final cell in line) {
          if (!box.contains(cell)) lineRest |= candidates[cell];
        }
        final step =
            _eliminate(Technique.lockedCandidates, overlap & ~boxRest, [
              for (final cell in line)
                if (!box.contains(cell)) cell,
            ]) ??
            _eliminate(Technique.lockedCandidates, overlap & ~lineRest, [
              for (final cell in box)
                if (!line.contains(cell)) cell,
            ]);
        if (step != null) return step;
      }
    }
    return null;
  }

  /// [size] cells of a unit that share only [size] digits use those digits up.
  Step? _nakedSubset(int size, Technique technique) {
    for (final unit in units) {
      final cells = [
        for (final cell in unit)
          if (candidates[cell] != 0 && bitCount[candidates[cell]] <= size) cell,
      ];
      for (final pick in _combinations(cells.length, size)) {
        var mask = 0;
        for (final i in pick) {
          mask |= candidates[cells[i]];
        }
        if (bitCount[mask] != size) continue;
        final chosen = [for (final i in pick) cells[i]];
        final step = _eliminate(technique, mask, [
          for (final cell in unit)
            if (!chosen.contains(cell)) cell,
        ]);
        if (step != null) return step;
      }
    }
    return null;
  }

  /// [size] digits that fit only [size] cells of a unit leave no room there
  /// for other digits.
  Step? _hiddenSubset(int size, Technique technique) {
    for (final unit in units) {
      final digits = <int>[];
      final positions = <int>[];
      for (var bit = 1; bit <= allDigits; bit <<= 1) {
        final mask = _positions(unit, bit);
        if (mask != 0 && bitCount[mask] <= size) {
          digits.add(bit);
          positions.add(mask);
        }
      }
      for (final pick in _combinations(digits.length, size)) {
        var where = 0;
        var mask = 0;
        for (final i in pick) {
          where |= positions[i];
          mask |= digits[i];
        }
        if (bitCount[where] != size) continue;
        final step = _eliminate(technique, allDigits & ~mask, [
          for (var i = 0; i < 9; i++)
            if (where >> i & 1 != 0) unit[i],
        ]);
        if (step != null) return step;
      }
    }
    return null;
  }

  /// When [size] parallel lines can hold a digit only in the same [size]
  /// crossing lines, the digit is ruled out elsewhere in those.
  Step? _fish(int size, Technique technique) {
    for (var bit = 1; bit <= allDigits; bit <<= 1) {
      for (final (base, cover) in [(rows, cols), (cols, rows)]) {
        final lines = <int>[];
        final positions = <int>[];
        for (var i = 0; i < 9; i++) {
          final mask = _positions(base[i], bit);
          if (mask != 0 && bitCount[mask] <= size) {
            lines.add(i);
            positions.add(mask);
          }
        }
        for (final pick in _combinations(lines.length, size)) {
          var where = 0;
          for (final i in pick) {
            where |= positions[i];
          }
          if (bitCount[where] != size) continue;
          final chosen = [for (final i in pick) lines[i]];
          final step = _eliminate(technique, bit, [
            for (var c = 0; c < 9; c++)
              if (where >> c & 1 != 0)
                for (var i = 0; i < 9; i++)
                  if (!chosen.contains(i)) cover[c][i],
          ]);
          if (step != null) return step;
        }
      }
    }
    return null;
  }

  /// A cell with digits AB that sees cells AC and BC: one of those two must
  /// be C, so C is ruled out wherever both are seen.
  Step? _xyWing() {
    for (var pivot = 0; pivot < cellCount; pivot++) {
      if (bitCount[candidates[pivot]] != 2) continue;
      final wings = [
        for (final cell in peers[pivot])
          if (bitCount[candidates[cell]] == 2 &&
              bitCount[candidates[cell] & candidates[pivot]] == 1)
            cell,
      ];
      for (final pick in _combinations(wings.length, 2)) {
        final (a, b) = (wings[pick[0]], wings[pick[1]]);
        final shared = candidates[a] & candidates[b];
        if (bitCount[shared] != 1 || shared & candidates[pivot] != 0) continue;
        final step = _eliminate(Technique.xyWing, shared, [
          for (final cell in peers[a])
            if (cell != pivot && arePeers(cell, b)) cell,
        ]);
        if (step != null) return step;
      }
    }
    return null;
  }

  /// Which places in [unit] (as a bit mask of indexes) can hold [bit].
  int _positions(List<int> unit, int bit) {
    var mask = 0;
    for (var i = 0; i < 9; i++) {
      if (candidates[unit[i]] & bit != 0) mask |= 1 << i;
    }
    return mask;
  }

  /// A step removing [mask] from [cells], or null if that changes nothing.
  Step? _eliminate(Technique technique, int mask, List<int> cells) {
    if (mask == 0) return null;
    final eliminations = {
      for (final cell in cells)
        if (candidates[cell] & mask != 0) cell: candidates[cell] & mask,
    };
    return eliminations.isEmpty
        ? null
        : Step.eliminate(technique, eliminations);
  }
}

final Map<(int, int), List<List<int>>> _combinationCache = {};

/// Every way to pick [size] of the indexes 0..[count]-1.
List<List<int>> _combinations(int count, int size) =>
    _combinationCache[(count, size)] ??= _pick(0, count, size);

List<List<int>> _pick(int from, int count, int size) => size == 0
    ? const [[]]
    : [
        for (var i = from; i <= count - size; i++)
          for (final rest in _pick(i + 1, count, size - 1)) [i, ...rest],
      ];
