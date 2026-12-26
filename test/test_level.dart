import 'package:sudoku_core/sudoku_core.dart';

/// The widely published example puzzle. Cell 2 must be 4 and cell 3 must be 6.
final testLevel = Level(
  number: 7,
  difficulty: Difficulty.easy,
  givens: Grid.parse(
    '530070000600195000098000060800060003400803001'
    '700020006060000280000419005000080079',
  ),
  solution: Grid.parse(
    '534678912672195348198342567859761423426853791'
    '713924856961537284287419635345286179',
  ),
);

/// Enters every correct digit through [enter], leaving out [except].
void solveWith(bool Function(int cell, int digit) enter, {int? except}) {
  for (var cell = 0; cell < 81; cell++) {
    if (cell != except) enter(cell, testLevel.solution[cell]);
  }
}
