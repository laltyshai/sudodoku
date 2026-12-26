import 'package:material_ui/material_ui.dart';

/// All colours of the app start here.
ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF2F6B5E),
    brightness: brightness,
  );
  return ThemeData(
    colorScheme: scheme,
    extensions: [
      BoardColors(
        line: scheme.outlineVariant,
        boxLine: scheme.onSurface,
        clue: scheme.onSurface,
        entry: scheme.primary,
        wrong: scheme.onErrorContainer,
        note: scheme.onSurfaceVariant,
        cell: scheme.surfaceContainerLowest,
        related: scheme.surfaceContainerHigh,
        sameDigit: scheme.secondaryContainer,
        selected: scheme.primaryContainer,
        wrongCell: scheme.errorContainer,
      ),
    ],
  );
}

/// The colours of the sudoku board.
class BoardColors extends ThemeExtension<BoardColors> {
  const BoardColors({
    required this.line,
    required this.boxLine,
    required this.clue,
    required this.entry,
    required this.wrong,
    required this.note,
    required this.cell,
    required this.related,
    required this.sameDigit,
    required this.selected,
    required this.wrongCell,
  });

  static BoardColors of(BuildContext context) =>
      Theme.of(context).extension<BoardColors>()!;

  final Color line;
  final Color boxLine;
  final Color clue;
  final Color entry;
  final Color wrong;
  final Color note;
  final Color cell;
  final Color related;
  final Color sameDigit;
  final Color selected;
  final Color wrongCell;

  @override
  BoardColors copyWith() => this;

  // The board switches theme at once instead of fading.
  @override
  BoardColors lerp(BoardColors? other, double t) =>
      t < 0.5 || other == null ? this : other;
}
