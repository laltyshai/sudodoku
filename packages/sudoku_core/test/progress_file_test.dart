import 'package:sudoku_core/sudoku_core.dart';
import 'package:test/test.dart';

import 'known_puzzles.dart';

final levels = [
  for (var number = 1; number <= 9; number++)
    Level(
      number: number,
      difficulty: Difficulty.easy,
      givens: classic,
      solution: Grid.parse(classicSolution),
    ),
];

LevelResult won(int seconds, String at, {int wins = 1, int losses = 0}) =>
    LevelResult(
      wins: wins,
      losses: losses,
      bestTime: Duration(seconds: seconds),
      firstWonAt: DateTime.parse(at),
    );

/// An unfinished game with a note, a mistake and some correct digits.
GameState unfinished({int seconds = 42}) =>
    (Game(givens: classic, solution: Grid.parse(classicSolution))
          ..toggleNote(3, 6)
          ..enterDigit(2, 1)
          ..enterDigit(5, 8)
          ..addTime(Duration(seconds: seconds)))
        .state;

final sample = Progress(
  results: {
    2: const LevelResult(losses: 3),
    1: won(245, '2026-12-23T18:59:59.123Z', wins: 2),
  },
  winDays: {Day.parse('2026-12-24'), Day.parse('2026-12-23')},
  games: {3: unfinished()},
);

String encode(Progress progress) => encodeProgress(progress, levelSet: 'test');
Progress decode(String text) =>
    decodeProgress(text, levels: levels, levelSet: 'test');

Matcher throwsMessage(String part) => throwsA(
  isA<FormatException>().having((e) => e.message, 'message', contains(part)),
);

void main() {
  group('Progress file', () {
    final text = encode(sample);

    test('is readable CSV with every row the same width', () {
      final lines = text.split('\r\n');
      expect(lines.first, 'sudodoku,1,test');
      expect(lines[2], 'result,1,2,0,245000,2026-12-23T18:59:59.123Z,,');
      expect(lines[3], 'result,2,0,3,,,,');
      expect(lines[4], 'day,,,,,,2026-12-23,');
      expect(lines.last, isEmpty);
      for (final line in lines.sublist(1, lines.length - 1)) {
        expect(','.allMatches(line), hasLength(7), reason: line);
      }
    });

    test('brings everything back except undo steps', () {
      final result = decode(text);
      expect(encode(result), text);
      final game = result.games[3]!;
      expect(game.digits, sample.games[3]!.digits);
      expect(game.notes, sample.games[3]!.notes);
      expect(game.mistakes, 1);
      expect(game.elapsed, const Duration(seconds: 42));
      expect(game.canUndo, isFalse);
    });

    test('works without any progress', () {
      final result = decode(encode(const Progress()));
      expect(result.results, isEmpty);
      expect(result.winDays, isEmpty);
      expect(result.games, isEmpty);
    });

    test('survives being saved by a spreadsheet', () {
      final semicolons = text.replaceAll(',', ';');
      final variants = {
        'semicolons': semicolons,
        'mark at the start': '\uFEFF$text',
        'line endings': text.replaceAll('\r\n', '\n'),
        'no last line ending': text.trimRight(),
        'first row padded': text.replaceFirst(',test', ',test,,,,,'),
        'empty rows': '$text,,,,,,,\r\n\r\n',
        'local dates': semicolons
            .replaceAll('2026-12-23;', '23.12.2026;')
            .replaceAll('2026-12-24;', '24.12.2026;'),
        'quotes': [
          for (final line in text.trimRight().split('\r\n'))
            line.split(',').map((field) => '"$field"').join(','),
        ].join('\r\n'),
        'trailing separators dropped': text.replaceAll(
          RegExp(',+\r\n'),
          '\r\n',
        ),
      };
      variants.forEach((name, variant) {
        expect(variant, isNot(text), reason: name);
        expect(encode(decode(variant)), text, reason: name);
      });
    });

    test('refuses files that are not for this app or these levels', () {
      for (final other in ['', 'hello', 'name,age\r\nAnn,5\r\n', '\u0000PNG']) {
        expect(() => decode(other), throwsMessage('not a Sudodoku'));
      }
      expect(
        () => decode(text.replaceFirst(',1,', ',2,')),
        throwsMessage('another version'),
      );
      expect(
        () => decode(text.replaceFirst(',test', ',draft')),
        throwsMessage('different set'),
      );
      expect(
        () => decode(text.replaceFirst('wins,losses', 'losses,wins')),
        throwsMessage('column names'),
      );
    });

    test('refuses a file cut off at any point', () {
      for (var length = 0; length < text.length; length++) {
        // Without only the last separators, nothing is missing yet.
        final cut = text.substring(0, length);
        if (cut.contains('\r\nend')) continue;
        expect(() => decode(cut), throwsFormatException, reason: '$length');
      }
    });

    test('names the line of a mistake', () {
      void refuses(String row, String message) => expect(
        () => decode(text.replaceFirst('end,', '$row\r\nend,')),
        throwsMessage('Line 8: $message'),
        reason: row,
      );
      const at = '2026-12-23T18:59:59.000Z';
      final game = encodeGame(unfinished(), includeHistory: false);

      refuses('result,10,1,0,5000,$at,,', 'level 10 is not');
      refuses('result,0,1,0,5000,$at,,', 'level 0 is not');
      refuses('result,x,1,0,5000,$at,,', 'wrong level');
      refuses('result,1,1,0,5000,$at,,', 'level 1 has two results');
      refuses('result,5,-1,0,5000,$at,,', 'wrong number of wins');
      refuses('result,5,1,,5000,$at,,', 'wrong number of losses');
      refuses('result,5,1,0,4:05,$at,,', 'wrong best time');
      refuses('result,5,1,0,5000,2026-13-23T18:59:59.000Z,,', 'wrong time');
      refuses('result,5,1,0,5000,yesterday,,', 'wrong time');
      refuses('result,5,0,0,,,,', 'a result needs');
      refuses('result,5,1,0,,$at,,', 'a best time');
      refuses('result,5,1,0,5000,,,', 'a best time');
      refuses('result,5,0,1,5000,,,', 'a best time');
      refuses('result,5,1,0,5000,$at,2026-12-23,', 'unexpected');
      refuses('day,,,,,,2026-02-30,', 'wrong date');
      refuses('day,,,,,,30.02.2026,', 'wrong date');
      refuses('day,,,,,,12/23/2026,', 'wrong date');
      refuses('game,3,,,,,,$game', 'level 3 has two');
      refuses('game,5,,,,,,${game.replaceFirst('5', '4')}', 'the unfinished');
      refuses('other,5,,,,,,', 'unexpected');
      refuses('day,,,,,,2026-12-25,,extra', 'unexpected');
      refuses('end,,,,,,,', 'unexpected');
    });

    test('refuses a game that is over', () {
      final game = Game(givens: classic, solution: Grid.parse(classicSolution));
      for (final digit in [1, 2, 8]) {
        game.enterDigit(2, digit);
      }
      expect(game.state.status, GameStatus.lost);
      expect(
        () => decode(encode(Progress(games: {4: game.state}))),
        throwsMessage('already over'),
      );
    });
  });

  group('Merging', () {
    test('keeps the best of both', () {
      final merged =
          Progress(
            results: {
              1: won(100, '2026-12-20T10:00:00.000Z', wins: 1, losses: 4),
              2: won(50, '2026-12-21T10:00:00.000Z'),
            },
            winDays: {Day.parse('2026-12-20'), Day.parse('2026-12-21')},
          ).merge(
            Progress(
              results: {
                1: won(90, '2026-12-22T10:00:00.000Z', wins: 3),
                2: const LevelResult(losses: 1),
                3: won(70, '2026-12-22T10:00:00.000Z'),
              },
              winDays: {Day.parse('2026-12-21'), Day.parse('2026-12-22')},
            ),
          );
      final first = merged.results[1]!;
      expect((first.wins, first.losses), (3, 4));
      expect(first.bestTime, const Duration(seconds: 90));
      expect(first.firstWonAt, DateTime.utc(2026, 12, 20, 10));
      expect(merged.results[2]!.bestTime, const Duration(seconds: 50));
      expect(merged.completedLevels, 3);
      expect(merged.winDays, hasLength(3));
    });

    test('twice gives the same as once', () {
      final here = Progress(results: {1: won(9, '2026-12-01T10:00:00.000Z')});
      final once = here.merge(sample);
      expect(encode(once.merge(sample)), encode(once));
      expect(encode(sample.merge(sample)), encode(sample));
    });

    test('with nothing changes nothing, either way', () {
      expect(encode(sample.merge(const Progress())), encode(sample));
      expect(encode(const Progress().merge(sample)), encode(sample));
    });

    test('keeps the unfinished game that is here', () {
      final merged = Progress(games: {3: unfinished(seconds: 7)}).merge(sample);
      expect(merged.games[3]!.elapsed, const Duration(seconds: 7));
    });

    test('does not bring back a game that was finished here since', () {
      final here = Progress(results: {3: won(9, '2026-12-25T10:00:00.000Z')});
      expect(here.merge(sample).games, isEmpty);
    });

    test('brings a replay of a level that is finished in both', () {
      final result = {3: won(9, '2026-12-25T10:00:00.000Z')};
      final file = Progress(results: result, games: {3: unfinished()});
      expect(Progress(results: result).merge(file).games, hasLength(1));
    });
  });
}
