import 'package:sudoku_core/sudoku_core.dart';

/// `4:05`, or `1:04:05` from an hour up.
String formatTime(Duration time) {
  String two(int value) => value.toString().padLeft(2, '0');
  final seconds = two(time.inSeconds % 60);
  return time.inHours > 0
      ? '${time.inHours}:${two(time.inMinutes % 60)}:$seconds'
      : '${time.inMinutes}:$seconds';
}

/// `1 level` or `5 levels`.
String formatCount(int count, String noun) =>
    count == 1 ? '1 $noun' : '$count ${noun}s';

String formatDays(int days) => formatCount(days, 'day');

extension DifficultyLabel on Difficulty {
  String get label => switch (this) {
    Difficulty.easy => 'Easy',
    Difficulty.medium => 'Medium',
    Difficulty.hard => 'Hard',
    Difficulty.expert => 'Expert',
  };
}
