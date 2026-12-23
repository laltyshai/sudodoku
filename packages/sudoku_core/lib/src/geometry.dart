/// Fixed relationships between the 81 cells, numbered row by row from 0.
library;

const cellCount = 81;

/// Bit mask with all nine digits set. Digit `d` is bit `d - 1`.
const allDigits = 0x1FF;

int rowOf(int cell) => cell ~/ 9;
int colOf(int cell) => cell % 9;
int boxOf(int cell) => cell ~/ 27 * 3 + cell % 9 ~/ 3;

final List<List<int>> rows = _group(rowOf);
final List<List<int>> cols = _group(colOf);
final List<List<int>> boxes = _group(boxOf);

/// All 27 units: rows, then columns, then boxes.
final List<List<int>> units = List.unmodifiable([...rows, ...cols, ...boxes]);

/// For each cell, the 20 other cells that may not repeat its digit.
final List<List<int>> peers = List.unmodifiable([
  for (var a = 0; a < cellCount; a++)
    List<int>.unmodifiable([
      for (var b = 0; b < cellCount; b++)
        if (a != b && arePeers(a, b)) b,
    ]),
]);

bool arePeers(int a, int b) =>
    a != b &&
    (rowOf(a) == rowOf(b) || colOf(a) == colOf(b) || boxOf(a) == boxOf(b));

List<List<int>> _group(int Function(int) key) => List.unmodifiable([
  for (var unit = 0; unit < 9; unit++)
    List<int>.unmodifiable([
      for (var cell = 0; cell < cellCount; cell++)
        if (key(cell) == unit) cell,
    ]),
]);

/// Number of set bits for every 9-bit mask.
final List<int> bitCount = List.unmodifiable([
  for (var mask = 0; mask <= allDigits; mask++)
    [for (var bit = 0; bit < 9; bit++) mask >> bit & 1].reduce((a, b) => a + b),
]);
