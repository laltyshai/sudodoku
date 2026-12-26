import 'package:material_ui/material_ui.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../../controllers/progress_controller.dart';
import '../format.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.progress});

  final ProgressController progress;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Statistics')),
    body: ListenableBuilder(
      listenable: progress,
      builder: (context, _) {
        final streak = progress.streak;
        return ListView(
          children: [
            _row('Current streak', formatDays(streak.current)),
            _row('Best streak', formatDays(streak.best)),
            _row('Games won', '${progress.wins}'),
            _row('Games lost', '${progress.losses}'),
            const Divider(),
            for (final difficulty in Difficulty.values)
              _difficultyRow(difficulty, progress.statsOf(difficulty)),
          ],
        );
      },
    ),
  );

  Widget _row(String label, String value) => ListTile(
    title: Text(label),
    trailing: Builder(
      builder: (context) =>
          Text(value, style: Theme.of(context).textTheme.titleMedium),
    ),
  );

  Widget _difficultyRow(Difficulty difficulty, DifficultyStats stats) =>
      ListTile(
        title: Text(difficulty.label),
        subtitle: Text('${stats.completed} of ${stats.total} levels finished'),
        trailing: switch (stats.fastest) {
          final time? => Text('Fastest ${formatTime(time)}'),
          null => null,
        },
      );
}
