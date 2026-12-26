import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sudodoku/data/level_loader.dart';
import 'package:sudoku_core/sudoku_core.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the bundled levels are numbered, solvable and graded right', () async {
    final levels = await loadLevels(rootBundle);
    expect(levels, isNotEmpty);
    for (final (i, level) in levels.indexed) {
      expect(level.number, i + 1);
      final result = grade(level.givens)!;
      expect(result.difficulty, level.difficulty);
      expect(result.solution, level.solution);
    }
  });
}
