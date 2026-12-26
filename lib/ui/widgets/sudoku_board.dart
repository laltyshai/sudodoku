import 'package:material_ui/material_ui.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../theme.dart';

/// Draws a game and reports taps. Knows nothing about what they do.
class SudokuBoard extends StatelessWidget {
  const SudokuBoard({
    super.key,
    required this.state,
    required this.selected,
    required this.highlightSame,
    required this.onSelect,
  });

  final GameState state;
  final int? selected;
  final bool highlightSame;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = BoardColors.of(context);
    return AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: colors.boxLine, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var row = 0; row < 9; row++)
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var col = 0; col < 9; col++)
                      Expanded(child: _cell(row * 9 + col, colors)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _cell(int cell, BoardColors colors) => _Cell(
    key: ValueKey('cell-$cell'),
    cell: cell,
    state: state,
    background: _background(cell, colors),
    isSelected: cell == selected,
    onTap: () => onSelect(cell),
  );

  Color _background(int cell, BoardColors colors) {
    final selected = this.selected;
    if (cell == selected) return colors.selected;
    if (state.isWrong(cell)) return colors.wrongCell;
    if (selected == null) return colors.cell;
    if (highlightSame &&
        state.digits[cell] != 0 &&
        state.digits[cell] == state.digits[selected]) {
      return colors.sameDigit;
    }
    return arePeers(cell, selected) ? colors.related : colors.cell;
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    super.key,
    required this.cell,
    required this.state,
    required this.background,
    required this.isSelected,
    required this.onTap,
  });

  final int cell;
  final GameState state;
  final Color background;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = BoardColors.of(context);
    final (row, col) = (cell ~/ 9, cell % 9);
    BorderSide side(int index) => index == 8
        ? BorderSide.none
        : index % 3 == 2
        ? BorderSide(color: colors.boxLine, width: 1.5)
        : BorderSide(color: colors.line, width: 0.5);

    return Semantics(
      label: _description(row, col),
      selected: isSelected,
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: background,
            border: Border(right: side(col), bottom: side(row)),
          ),
          child: state.digits[cell] != 0 ? _digit(colors) : _notes(colors),
        ),
      ),
    );
  }

  Widget _digit(BoardColors colors) {
    final wrong = state.isWrong(cell);
    return Padding(
      padding: const EdgeInsets.all(3),
      child: FittedBox(
        child: Text(
          '${state.digits[cell]}',
          style: TextStyle(
            color: state.isGiven(cell)
                ? colors.clue
                : wrong
                ? colors.wrong
                : colors.entry,
            fontWeight: state.isGiven(cell) ? FontWeight.w600 : FontWeight.w400,
            // Colour alone would be hard to see for some players.
            decoration: wrong ? TextDecoration.lineThrough : null,
            decorationColor: colors.wrong,
          ),
        ),
      ),
    );
  }

  Widget _notes(BoardColors colors) {
    if (state.notes[cell] == 0) return const SizedBox.expand();
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Column(
        children: [
          for (var row = 0; row < 3; row++)
            Expanded(
              child: Row(
                children: [
                  for (var digit = row * 3 + 1; digit <= row * 3 + 3; digit++)
                    Expanded(
                      child: state.hasNote(cell, digit)
                          ? FittedBox(
                              child: Text(
                                '$digit',
                                style: TextStyle(color: colors.note),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _description(int row, int col) {
    final digit = state.digits[cell];
    final notes = [
      for (var d = 1; d <= 9; d++)
        if (state.hasNote(cell, d)) d,
    ];
    final content = digit != 0
        ? '$digit${state.isGiven(cell)
              ? ', clue'
              : state.isWrong(cell)
              ? ', wrong'
              : ''}'
        : notes.isEmpty
        ? 'empty'
        : 'notes ${notes.join(' ')}';
    return 'Row ${row + 1}, column ${col + 1}: $content';
  }
}
