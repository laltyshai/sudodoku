import 'day.dart';

/// Consecutive days with at least one win.
class Streak {
  const Streak._({
    required this.current,
    required this.best,
    required this.wonToday,
  });

  /// Works the streak out from the days with a win. It is never stored, so it
  /// cannot get out of step with them.
  factory Streak.of(Iterable<Day> winDays, {required Day today}) {
    final days = winDays.toSet();
    int lengthEndingAt(Day day) {
      var length = 0;
      for (; days.contains(day); day = day.previous) {
        length++;
      }
      return length;
    }

    var best = 0;
    var run = 0;
    Day? last;
    for (final day in days.toList()..sort()) {
      run = day.previous == last ? run + 1 : 1;
      if (run > best) best = run;
      last = day;
    }

    final wonToday = days.contains(today);
    return Streak._(
      // Until today is over, yesterday's streak can still be continued.
      current: lengthEndingAt(wonToday ? today : today.previous),
      best: best,
      wonToday: wonToday,
    );
  }

  final int current;
  final int best;
  final bool wonToday;
}
