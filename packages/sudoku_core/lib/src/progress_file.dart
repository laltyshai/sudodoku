import 'day.dart';
import 'game_save.dart';
import 'game_state.dart';
import 'level.dart';
import 'level_result.dart';
import 'progress.dart';

const _name = 'sudodoku';
const _version = '1';
const _columns = [
  'type',
  'level',
  'wins',
  'losses',
  'best_time_ms',
  'first_won_at',
  'day',
  'game',
];

/// Writes [progress] as CSV text for [decodeProgress].
///
/// The first row names the format, its version and the [levelSet] that the
/// level numbers belong to. The last row marks the file as complete. Undo
/// steps are left out.
String encodeProgress(Progress progress, {required String levelSet}) {
  final rows = [
    [_name, _version, levelSet],
    _columns,
    for (final number in progress.results.keys.toList()..sort())
      _resultRow(number, progress.results[number]!),
    for (final day in progress.winDays.toList()..sort())
      ['day', '', '', '', '', '', '$day', ''],
    for (final number in progress.games.keys.toList()..sort())
      [
        'game',
        '$number',
        ...List.filled(5, ''),
        encodeGame(progress.games[number]!, includeHistory: false),
      ],
    ['end', ...List.filled(7, '')],
  ];
  return [for (final row in rows) '${row.join(',')}\r\n'].join();
}

List<String> _resultRow(int number, LevelResult result) => [
  'result',
  '$number',
  '${result.wins}',
  '${result.losses}',
  '${result.bestTime?.inMilliseconds ?? ''}',
  result.firstWonAt?.toUtc().toIso8601String() ?? '',
  '',
  '',
];

/// Reads the text written by [encodeProgress], also after a spreadsheet has
/// saved it with semicolons, quotes or `31.12.2026` dates.
///
/// Throws a [FormatException] with a message for the player when anything in
/// the file is wrong. There is no partial result.
Progress decodeProgress(
  String text, {
  required List<Level> levels,
  required String levelSet,
}) {
  final rows = _splitRows(text);
  if (rows.isEmpty || rows.first.$2.first != _name) {
    throw const FormatException('This is not a Sudodoku progress file.');
  }
  final [_, version, fileLevelSet, ...] = rows.first.$2;
  if (version != _version) {
    throw const FormatException(
      'This file was made by another version of the app. Update the app and '
      'try again.',
    );
  }
  if (fileLevelSet != levelSet) {
    throw const FormatException(
      'This file belongs to a different set of levels.',
    );
  }
  if (rows.length < 2 || rows[1].$2.join(',') != _columns.join(',')) {
    throw const FormatException('The column names are missing or changed.');
  }
  if (rows.last.$2.first != 'end') {
    throw const FormatException('The end of the file is missing.');
  }

  final byNumber = {for (final level in levels) level.number: level};
  final results = <int, LevelResult>{};
  final winDays = <Day>{};
  final games = <int, GameState>{};

  Level findLevel(String number) {
    final level = byNumber[_parseCount(number, 'level')];
    if (level == null) {
      throw FormatException('level $number is not in this version of the app');
    }
    return level;
  }

  void readRow(List<String> row) {
    switch (row) {
      case ['result', final level, _, _, _, _, '', '']:
        final number = findLevel(level).number;
        if (results.containsKey(number)) {
          throw FormatException('level $number has two results');
        }
        results[number] = _parseResult(row);
      case ['day', '', '', '', '', '', final day, '']:
        winDays.add(_parseDay(day));
      case ['game', final number, '', '', '', '', '', final game]:
        final level = findLevel(number);
        if (games.containsKey(level.number)) {
          throw FormatException('level $number has two unfinished games');
        }
        games[level.number] = _parseGame(game, level);
      default:
        throw const FormatException('unexpected content');
    }
  }

  for (final (line, row) in rows.sublist(2, rows.length - 1)) {
    try {
      readRow(row);
    } on FormatException catch (e) {
      throw FormatException('Line $line: ${e.message}.');
    }
  }
  return Progress(results: results, winDays: winDays, games: games);
}

/// Splits [text] into its line numbers and fields, without empty rows. Every
/// row gets the full number of columns. No valid value contains a separator
/// or a quote, so the surrounding quotes are all there is to remove.
List<(int, List<String>)> _splitRows(String text) {
  final lines = text.replaceFirst('\uFEFF', '').split(RegExp(r'\r\n|\r|\n'));
  final separator = lines.first.contains(';') ? ';' : ',';
  final rows = <(int, List<String>)>[];
  for (final (i, line) in lines.indexed) {
    final row = [for (final field in line.split(separator)) _unquote(field)];
    if (row.every((field) => field.isEmpty)) continue;
    while (row.length < _columns.length) {
      row.add('');
    }
    rows.add((i + 1, row));
  }
  return rows;
}

String _unquote(String field) {
  final text = field.trim();
  return text.length >= 2 && text.startsWith('"') && text.endsWith('"')
      ? text.substring(1, text.length - 1)
      : text;
}

LevelResult _parseResult(List<String> row) {
  final [_, _, wins, losses, bestTime, firstWonAt, ...] = row;
  final result = LevelResult(
    wins: _parseCount(wins, 'number of wins'),
    losses: _parseCount(losses, 'number of losses'),
    bestTime: bestTime.isEmpty
        ? null
        : Duration(milliseconds: _parseCount(bestTime, 'best time')),
    firstWonAt: firstWonAt.isEmpty ? null : _parseTime(firstWonAt),
  );
  if (result.wins + result.losses == 0) {
    throw const FormatException('a result needs a win or a loss');
  }
  if (result.isCompleted != (result.bestTime != null) ||
      result.isCompleted != (result.firstWonAt != null)) {
    throw const FormatException(
      'a best time and first win are needed for a won level, and only there',
    );
  }
  return result;
}

GameState _parseGame(String text, Level level) {
  final GameState game;
  try {
    game = decodeGame(text, givens: level.givens, solution: level.solution);
  } on FormatException {
    throw const FormatException('the unfinished game is damaged');
  }
  if (!game.isPlaying) {
    throw const FormatException('the unfinished game is already over');
  }
  return game;
}

int _parseCount(String text, String what) =>
    RegExp(r'^[0-9]{1,12}$').hasMatch(text)
    ? int.parse(text)
    : throw FormatException('wrong $what');

DateTime _parseTime(String text) {
  final time = DateTime.tryParse(text);
  // Times that do not exist roll over, so they come out different.
  if (time == null || !time.isUtc || time.toIso8601String() != text) {
    throw const FormatException('wrong time of the first win');
  }
  return time;
}

Day _parseDay(String text) {
  final dotted = RegExp(r'^(\d{2})\.(\d{2})\.(\d{4})$').firstMatch(text);
  try {
    return Day.parse(
      dotted == null ? text : '${dotted[3]}-${dotted[2]}-${dotted[1]}',
    );
  } on FormatException {
    throw const FormatException('wrong date, use the form 2026-12-31');
  }
}
