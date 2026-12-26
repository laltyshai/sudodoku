import 'difficulty.dart';
import 'grid.dart';
import 'level.dart';

/// Writes levels as text, one per line: number, difficulty, clues, solution.
String encodeLevels(Iterable<Level> levels) => [
  for (final level in levels)
    '${level.number} ${level.difficulty.name} ${level.givens} '
        '${level.solution}\n',
].join();

/// Reads the text written by [encodeLevels].
List<Level> decodeLevels(String text) => [
  for (final line in text.split('\n'))
    if (line.isNotEmpty) _decodeLevel(line),
];

Level _decodeLevel(String line) {
  final fields = line.split(' ');
  if (fields.length != 4) throw FormatException('Not a level', line);
  final difficulty = Difficulty.values.asNameMap()[fields[1]];
  if (difficulty == null) throw FormatException('Unknown difficulty', line);
  return Level(
    number: int.parse(fields[0]),
    difficulty: difficulty,
    givens: Grid.parse(fields[2]),
    solution: Grid.parse(fields[3]),
  );
}
