/// A calendar date without a time or time zone.
class Day implements Comparable<Day> {
  /// The date that [time] shows on its own clock.
  Day.of(DateTime time) : this._(time.year, time.month, time.day);

  const Day._(this.year, this.month, this.day);

  /// Reads the `yyyy-MM-dd` form written by [toString].
  factory Day.parse(String text) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
    if (match != null) {
      final [year, month, day] = [
        for (var i = 1; i <= 3; i++) int.parse(match[i]!),
      ];
      final result = Day.of(DateTime.utc(year, month, day));
      // Dates like 30 February roll over, so they come out different.
      if (result.toString() == text) return result;
    }
    throw FormatException('Not a date', text);
  }

  final int year;
  final int month;
  final int day;

  // UTC has no daylight saving, so every day there is exactly 24 hours.
  Day get previous => Day.of(DateTime.utc(year, month, day - 1));

  @override
  String toString() =>
      '${'$year'.padLeft(4, '0')}-${'$month'.padLeft(2, '0')}-'
      '${'$day'.padLeft(2, '0')}';

  @override
  int compareTo(Day other) => toString().compareTo(other.toString());

  @override
  bool operator ==(Object other) =>
      other is Day &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);
}
