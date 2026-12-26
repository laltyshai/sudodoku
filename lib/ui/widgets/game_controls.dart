import 'package:material_ui/material_ui.dart';
import 'package:sudoku_core/sudoku_core.dart';

/// The tools and number pad below (or beside) the board.
class GameControls extends StatelessWidget {
  const GameControls({
    super.key,
    required this.state,
    required this.enabled,
    required this.takingNotes,
    required this.onUndo,
    required this.onRedo,
    required this.onErase,
    required this.onToggleNotes,
    required this.onHint,
    required this.onDigit,
  });

  final GameState state;
  final bool enabled;
  final bool takingNotes;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onErase;
  final VoidCallback onToggleNotes;
  final VoidCallback onHint;
  final ValueChanged<int> onDigit;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        children: [
          _tool(Icons.undo, 'Undo', state.canUndo ? onUndo : null),
          _tool(Icons.redo, 'Redo', state.canRedo ? onRedo : null),
          _tool(Icons.backspace_outlined, 'Erase', onErase),
          _tool(
            takingNotes ? Icons.edit : Icons.edit_outlined,
            'Notes ${takingNotes ? 'on' : 'off'}',
            onToggleNotes,
            active: takingNotes,
          ),
          _tool(
            Icons.lightbulb_outline,
            'Hint (${state.hintsLeft})',
            state.hintsLeft > 0 ? onHint : null,
          ),
        ],
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          for (var digit = 1; digit <= 9; digit++)
            Expanded(
              child: _DigitKey(
                key: ValueKey('digit-$digit'),
                digit: digit,
                remaining: state.remaining(digit),
                takingNotes: takingNotes,
                onPressed: enabled && state.remaining(digit) > 0
                    ? () => onDigit(digit)
                    : null,
              ),
            ),
        ],
      ),
    ],
  );

  Widget _tool(
    IconData icon,
    String label,
    VoidCallback? onPressed, {
    bool active = false,
  }) => Expanded(
    child: Builder(
      builder: (context) => TextButton(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          backgroundColor: active
              ? Theme.of(context).colorScheme.primaryContainer
              : null,
        ),
        onPressed: enabled ? onPressed : null,
        child: Column(
          children: [
            Icon(icon),
            const SizedBox(height: 4),
            FittedBox(child: Text(label, maxLines: 1)),
          ],
        ),
      ),
    ),
  );
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({
    super.key,
    required this.digit,
    required this.remaining,
    required this.takingNotes,
    required this.onPressed,
  });

  final int digit;
  final int remaining;
  final bool takingNotes;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: '${takingNotes ? 'Note ' : ''}$digit, $remaining left',
      button: true,
      enabled: onPressed != null,
      excludeSemantics: true,
      onTap: onPressed,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Opacity(
          opacity: onPressed == null ? 0.3 : 1,
          child: SizedBox(
            height: 64,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  height: 38,
                  child: FittedBox(
                    child: Text(
                      '$digit',
                      style: TextStyle(
                        fontSize: takingNotes ? 22 : 30,
                        color: takingNotes
                            ? scheme.onSurfaceVariant
                            : scheme.primary,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 16,
                  child: FittedBox(
                    child: Text(
                      '$remaining',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
