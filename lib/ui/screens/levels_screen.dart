import 'package:material_ui/material_ui.dart';
import 'package:sudoku_core/sudoku_core.dart' hide isUnlocked;

import '../../controllers/progress_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../controllers/transfer_controller.dart';
import '../../data/progress_store.dart';
import '../format.dart';
import 'game_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';

class LevelsScreen extends StatelessWidget {
  const LevelsScreen({
    super.key,
    required this.store,
    required this.progress,
    required this.settings,
    required this.transfer,
  });

  final ProgressStore store;
  final ProgressController progress;
  final SettingsController settings;
  final TransferController transfer;

  void _push(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  void _play(BuildContext context, Level level) => _push(
    context,
    GameScreen(
      level: level,
      store: store,
      progress: progress,
      settings: settings,
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Sudodoku'),
      actions: [
        IconButton(
          tooltip: 'Statistics',
          onPressed: () => _push(context, StatsScreen(progress: progress)),
          icon: const Icon(Icons.bar_chart),
        ),
        IconButton(
          tooltip: 'Settings',
          onPressed: () => _push(
            context,
            SettingsScreen(
              settings: settings,
              progress: progress,
              transfer: transfer,
            ),
          ),
          icon: const Icon(Icons.settings_outlined),
        ),
      ],
    ),
    body: SafeArea(
      child: ListenableBuilder(
        listenable: Listenable.merge([progress, settings]),
        builder: (context, _) => CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              sliver: SliverToBoxAdapter(child: _header(context)),
            ),
            for (final levels in _byDifficulty(progress.levels)) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    levels.first.difficulty.label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 84,
                    mainAxisExtent: 72,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: levels.length,
                  itemBuilder: (context, i) => _tile(context, levels[i]),
                ),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    ),
  );

  Widget _header(BuildContext context) {
    final streak = progress.streak;
    final next = progress.nextLevel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          streak.current == 0
              ? 'Finish a level to start a streak'
              : streak.wonToday
              ? 'Streak: ${formatDays(streak.current)}'
              : 'Streak: ${formatDays(streak.current)}. '
                    'Finish a level today to keep it.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 12),
        if (next == null)
          const Text('You have finished every level.')
        else
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            onPressed: () => _play(context, next),
            child: Text(
              '${progress.isInProgress(next.number) ? 'Continue' : 'Play'} '
              'level ${next.number}',
            ),
          ),
      ],
    );
  }

  Widget _tile(BuildContext context, Level level) {
    final result = progress.resultOf(level.number);
    final open = settings.unlockAll || progress.isUnlocked(level.number);
    return _LevelTile(
      key: ValueKey('level-${level.number}'),
      number: level.number,
      bestTime: result.bestTime,
      isInProgress: progress.isInProgress(level.number),
      onTap: open ? () => _play(context, level) : null,
    );
  }
}

/// Splits [levels] wherever the difficulty changes.
List<List<Level>> _byDifficulty(List<Level> levels) {
  final groups = <List<Level>>[];
  for (final level in levels) {
    if (groups.isEmpty || groups.last.first.difficulty != level.difficulty) {
      groups.add([]);
    }
    groups.last.add(level);
  }
  return groups;
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({
    super.key,
    required this.number,
    required this.bestTime,
    required this.isInProgress,
    required this.onTap,
  });

  final int number;
  final Duration? bestTime;
  final bool isInProgress;

  /// Null while the level is locked.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final locked = onTap == null;
    final completed = bestTime != null;
    final (background, foreground) = completed
        ? (scheme.primaryContainer, scheme.onPrimaryContainer)
        : locked
        ? (scheme.surfaceContainerLow, scheme.onSurfaceVariant)
        : (scheme.surfaceContainerHighest, scheme.onSurface);
    return Semantics(
      label: [
        'Level $number',
        if (locked) 'locked',
        if (completed) 'completed, best time ${formatTime(bestTime!)}',
        if (isInProgress) 'in progress',
      ].join(', '),
      button: true,
      enabled: !locked,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$number',
                    style: TextStyle(fontSize: 20, color: foreground),
                  ),
                  if (isInProgress)
                    Icon(Icons.more_horiz, size: 18, color: foreground)
                  else if (completed)
                    Text(
                      formatTime(bestTime!),
                      style: TextStyle(fontSize: 13, color: foreground),
                    )
                  else if (locked)
                    Icon(Icons.lock_outline, size: 16, color: foreground),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
