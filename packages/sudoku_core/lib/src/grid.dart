import 'geometry.dart';

/// An immutable 9x9 grid. Digits are 1-9; 0 is an empty cell.
class Grid {
  Grid(Iterable<int> cells) : cells = List.unmodifiable(cells) {
    if (this.cells.length != cellCount) {
      throw FormatException(
        'A grid needs $cellCount cells, got ${this.cells.length}',
      );
    }
    for (final digit in this.cells) {
      if (digit < 0 || digit > 9) {
        throw FormatException('Not a sudoku digit: $digit');
      }
    }
  }

  /// Reads 81 characters, row by row. Both `0` and `.` mean empty.
  factory Grid.parse(String text) => Grid(
    text.split('').map((char) {
      if (char == '.') return 0;
      final code = char.codeUnitAt(0) - 0x30;
      if (code < 0 || code > 9) {
        throw FormatException('Unexpected character in grid', char);
      }
      return code;
    }),
  );

  final List<int> cells;

  int operator [](int cell) => cells[cell];

  int get clueCount => cells.where((digit) => digit != 0).length;

  bool get isFull => !cells.contains(0);

  /// Whether no digit repeats in any row, column or box.
  bool get isConsistent {
    for (final unit in units) {
      var seen = 0;
      for (final cell in unit) {
        if (cells[cell] == 0) continue;
        final bit = 1 << (cells[cell] - 1);
        if (seen & bit != 0) return false;
        seen |= bit;
      }
    }
    return true;
  }

  bool get isSolved => isFull && isConsistent;

  /// The inverse of [Grid.parse], with `0` for empty cells.
  @override
  String toString() => cells.join();

  @override
  bool operator ==(Object other) =>
      other is Grid && other.toString() == toString();

  @override
  int get hashCode => toString().hashCode;
}
