import 'package:material_ui/material_ui.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../../controllers/game_controller.dart';
import '../../controllers/progress_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../data/progress_store.dart';
import '../format.dart';
import '../widgets/confirm.dart';
import '../widgets/game_controls.dart';
import '../widgets/game_result.dart';
import '../widgets/sudoku_board.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.level,
    required this.store,
    required this.progress,
    required this.settings,
  });

  final Level level;
  final ProgressStore store;
  final ProgressController progress;
  final SettingsController settings;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  GameController? _game;
  int? _selected;
  bool _takingNotes = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    final game = await GameController.open(widget.level, widget.store);
    if (!mounted) return game.dispose();
    game.addListener(_onGameChanged);
    setState(() => _game = game);
  }

  void _onGameChanged() {
    setState(() {});
    if (!_game!.state.isPlaying) _refreshProgress(_game!);
  }

  /// Reads progress again once [game] has written everything.
  Future<void> _refreshProgress(GameController game) async {
    await game.flush();
    await widget.progress.refresh();
  }

  @override
  void dispose() {
    final game = _game;
    if (game != null) {
      game.dispose();
      _refreshProgress(game);
    }
    super.dispose();
  }

  /// Runs [action] on the selected cell, or explains what is missing.
  void _onSelected(void Function(int cell) action) {
    final cell = _selected;
    if (cell != null) return action(cell);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Select a cell first')));
  }

  Future<void> _restart(GameController game) async {
    if (game.state.isPlaying) {
      final wasPaused = game.isPaused;
      game.pause();
      final confirmed = await confirm(
        context,
        title: 'Restart level?',
        message: 'Your digits, notes and time for this attempt will be lost.',
        action: 'Restart',
      );
      if (!mounted) return;
      if (!confirmed) {
        if (!wasPaused) game.resume();
        return;
      }
    }
    _selected = null;
    _takingNotes = false;
    game.restart();
  }

  void _openLevel(Level level) => Navigator.pushReplacement(
    context,
    MaterialPageRoute<void>(
      builder: (_) => GameScreen(
        level: level,
        store: widget.store,
        progress: widget.progress,
        settings: widget.settings,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final game = _game;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Level ${widget.level.number} · ${widget.level.difficulty.label}',
        ),
        actions: game == null
            ? null
            : [
                if (game.state.isPlaying)
                  IconButton(
                    tooltip: game.isPaused ? 'Resume' : 'Pause',
                    onPressed: game.isPaused ? game.resume : game.pause,
                    icon: Icon(game.isPaused ? Icons.play_arrow : Icons.pause),
                  ),
                IconButton(
                  tooltip: 'Restart level',
                  onPressed: () => _restart(game),
                  icon: const Icon(Icons.restart_alt),
                ),
              ],
      ),
      body: SafeArea(
        child: game == null
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.all(12),
                child: LayoutBuilder(
                  builder: (context, constraints) =>
                      constraints.maxWidth > constraints.maxHeight
                      ? _wide(game, constraints)
                      : _tall(game, constraints),
                ),
              ),
      ),
    );
  }

  Widget _tall(GameController game, BoxConstraints constraints) => Column(
    children: [
      _status(game),
      const SizedBox(height: 8),
      Expanded(child: Center(child: _board(game))),
      const SizedBox(height: 12),
      // With very large text this scrolls, rather than squeezing the board.
      ConstrainedBox(
        constraints: BoxConstraints(maxHeight: constraints.maxHeight * 0.45),
        child: SingleChildScrollView(child: _bottom(game)),
      ),
    ],
  );

  Widget _wide(GameController game, BoxConstraints constraints) => Row(
    children: [
      SizedBox(
        width: constraints.maxHeight.clamp(0, constraints.maxWidth * 0.55),
        child: Center(child: _board(game)),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              children: [
                _status(game),
                const SizedBox(height: 16),
                _bottom(game),
              ],
            ),
          ),
        ),
      ),
    ],
  );

  Widget _status(GameController game) => ListenableBuilder(
    listenable: widget.settings,
    builder: (context, _) => SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 16,
        children: [
          Text('Mistakes ${game.state.mistakes}/${GameState.maxMistakes}'),
          if (widget.settings.showTimer)
            ValueListenableBuilder(
              valueListenable: game.elapsed,
              builder: (context, time, _) => Text(
                formatTime(time),
                style: const TextStyle(
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _board(GameController game) => game.isPaused
      ? AspectRatio(
          aspectRatio: 1,
          child: ColoredBox(
            color: Theme.of(context).colorScheme.surfaceContainerHigh,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Paused',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: game.resume,
                    child: const Text('Resume'),
                  ),
                ],
              ),
            ),
          ),
        )
      : SudokuBoard(
          state: game.state,
          selected: _selected,
          highlightSame: widget.settings.highlightSame,
          onSelect: (cell) => setState(() => _selected = cell),
        );

  Widget _bottom(GameController game) => game.state.isPlaying
      ? GameControls(
          state: game.state,
          enabled: !game.isPaused,
          takingNotes: _takingNotes,
          onUndo: game.undo,
          onRedo: game.redo,
          onErase: () => _onSelected(game.erase),
          onToggleNotes: () => setState(() => _takingNotes = !_takingNotes),
          onHint: () => _onSelected(game.hint),
          onDigit: (digit) => _onSelected(
            (cell) => _takingNotes
                ? game.toggleNote(cell, digit)
                : game.enterDigit(cell, digit),
          ),
        )
      : ListenableBuilder(
          listenable: widget.progress,
          builder: (context, _) {
            final next = widget.progress.levelAfter(widget.level);
            return GameResult(
              state: game.state,
              result: widget.progress.resultOf(widget.level.number),
              streak: widget.progress.streak,
              onRestart: () => _restart(game),
              onNext: next == null ? null : () => _openLevel(next),
              onLevels: () => Navigator.pop(context),
            );
          },
        );
}
