import 'package:sudoku_core/sudoku_core.dart';
import 'package:test/test.dart';

List<Day> days(List<String> texts) => texts.map(Day.parse).toList();

(int, int, bool) streak(List<String> wins, String today) {
  final result = Streak.of(days(wins), today: Day.parse(today));
  return (result.current, result.best, result.wonToday);
}

void main() {
  group('Day', () {
    test('follows the clock it is given, right up to midnight', () {
      expect('${Day.of(DateTime(2026, 12, 23, 23, 59, 59))}', '2026-12-23');
      expect('${Day.of(DateTime(2026, 12, 24))}', '2026-12-24');
    });

    test('steps back over months, years and leap days', () {
      expect('${Day.parse('2027-01-01').previous}', '2026-12-31');
      expect('${Day.parse('2028-03-01').previous}', '2028-02-29');
      expect('${Day.parse('2026-03-01').previous}', '2026-02-28');
    });

    test('rejects dates that do not exist', () {
      for (final text in ['2026-02-30', '2026-13-01', '23.12.2026', '']) {
        expect(() => Day.parse(text), throwsFormatException, reason: text);
      }
    });
  });

  group('Streak', () {
    test('is empty without wins', () {
      expect(streak([], '2026-12-23'), (0, 0, false));
    });

    test('grows with consecutive days, across a new year', () {
      final wins = ['2026-12-30', '2026-12-31', '2027-01-01'];
      expect(streak(wins, '2027-01-01'), (3, 3, true));
    });

    test('is still alive the day after, before playing', () {
      expect(streak(['2026-12-21', '2026-12-22'], '2026-12-23'), (2, 2, false));
    });

    test('ends after a whole missed day, but keeps the best', () {
      final wins = ['2026-12-20', '2026-12-21'];
      expect(streak(wins, '2026-12-23'), (0, 2, false));
      expect(streak([...wins, '2026-12-23'], '2026-12-23'), (1, 2, true));
    });

    test('ignores order and repeats', () {
      final wins = ['2026-12-23', '2026-12-21', '2026-12-22', '2026-12-22'];
      expect(streak(wins, '2026-12-23'), (3, 3, true));
    });

    test('ignores days ahead of today, as after flying west', () {
      final wins = ['2026-12-22', '2026-12-23', '2026-12-24'];
      expect(streak(wins, '2026-12-23').$1, 2);
    });
  });

  test('a result keeps the best time and the first win', () {
    final first = DateTime.utc(2026, 12, 23);
    final result = const LevelResult()
        .afterLoss()
        .afterWin(const Duration(minutes: 5), first)
        .afterWin(
          const Duration(minutes: 3),
          first.add(const Duration(days: 1)),
        )
        .afterWin(
          const Duration(minutes: 4),
          first.add(const Duration(days: 2)),
        );
    expect((result.wins, result.losses), (3, 1));
    expect(result.bestTime, const Duration(minutes: 3));
    expect(result.firstWonAt, first);
    expect(const LevelResult().afterLoss().isCompleted, isFalse);
  });

  test('levels open one after another', () {
    expect(isUnlocked(1, {}), isTrue);
    expect(isUnlocked(2, {}), isFalse);
    expect(isUnlocked(2, {1}), isTrue);
    expect(isUnlocked(3, {1}), isFalse);
    expect(isUnlocked(5, {5}), isTrue);
  });
}
