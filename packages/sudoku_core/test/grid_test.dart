import 'package:sudoku_core/sudoku_core.dart';
import 'package:test/test.dart';

void main() {
  test('parses both empty markers and round-trips', () {
    final text = '53..7....${'0' * 72}';
    final grid = Grid.parse(text);
    expect(grid[0], 5);
    expect(grid[2], 0);
    expect(grid.clueCount, 3);
    expect(Grid.parse(grid.toString()), grid);
  });

  test('rejects bad input', () {
    expect(() => Grid.parse('123'), throwsFormatException);
    expect(() => Grid.parse('x' * 81), throwsFormatException);
    expect(() => Grid(List.filled(81, 10)), throwsFormatException);
  });

  test('spots repeats in a row, column and box', () {
    Grid withOnes(int a, int b) =>
        Grid([for (var i = 0; i < 81; i++) i == a || i == b ? 1 : 0]);
    expect(withOnes(0, 8).isConsistent, isFalse);
    expect(withOnes(0, 72).isConsistent, isFalse);
    expect(withOnes(0, 20).isConsistent, isFalse);
    expect(withOnes(0, 30).isConsistent, isTrue);
  });
}
