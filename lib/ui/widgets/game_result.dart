import 'package:material_ui/material_ui.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../format.dart';

/// Shown in place of the controls once a game has ended.
class GameResult extends StatelessWidget {
  const GameResult({
    super.key,
    required this.state,
    required this.result,
    required this.streak,
    required this.onRestart,
    required this.onNext,
    required this.onLevels,
  });

  final GameState state;

  /// All-time result of the level, this game included.
  final LevelResult result;
  final Streak streak;
  final VoidCallback onRestart;

  /// Null when there is no next level.
  final VoidCallback? onNext;
  final VoidCallback onLevels;

  @override
  Widget build(BuildContext context) {
    final won = state.status == GameStatus.won;
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            won ? 'Level complete' : 'Three mistakes',
            style: text.headlineSmall,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          won
              ? 'Time ${formatTime(state.elapsed)}, '
                    'best ${formatTime(result.bestTime ?? state.elapsed)}\n'
                    'Streak: ${formatDays(streak.current)}'
              : 'This attempt is over. Restart to try the level again.',
          style: text.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            TextButton(onPressed: onLevels, child: const Text('Levels')),
            if (won) ...[
              OutlinedButton(
                onPressed: onRestart,
                child: const Text('Play again'),
              ),
              if (onNext != null)
                FilledButton(
                  onPressed: onNext,
                  child: const Text('Next level'),
                ),
            ] else
              FilledButton(onPressed: onRestart, child: const Text('Restart')),
          ],
        ),
      ],
    );
  }
}
