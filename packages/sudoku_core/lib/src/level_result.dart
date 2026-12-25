/// What has been achieved on one level over all attempts.
class LevelResult {
  const LevelResult({
    this.wins = 0,
    this.losses = 0,
    this.bestTime,
    this.firstWonAt,
  });

  final int wins;

  /// Attempts ended by the third mistake.
  final int losses;

  /// Null until the level is won.
  final Duration? bestTime;
  final DateTime? firstWonAt;

  bool get isCompleted => wins > 0;

  LevelResult afterWin(Duration time, DateTime at) => LevelResult(
    wins: wins + 1,
    losses: losses,
    bestTime: bestTime == null || time < bestTime! ? time : bestTime,
    firstWonAt: firstWonAt ?? at,
  );

  LevelResult afterLoss() => LevelResult(
    wins: wins,
    losses: losses + 1,
    bestTime: bestTime,
    firstWonAt: firstWonAt,
  );
}
