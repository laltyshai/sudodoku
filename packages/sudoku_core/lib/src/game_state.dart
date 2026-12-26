import 'geometry.dart';
import 'grid.dart';

enum GameStatus { playing, won, lost }

/// How one cell changed in a move. Notes are bit masks of digits.
class CellChange {
  const CellChange({
    required this.cell,
    required this.oldDigit,
    required this.newDigit,
    required this.oldNotes,
    required this.newNotes,
  });

  final int cell;
  final int oldDigit;
  final int newDigit;
  final int oldNotes;
  final int newNotes;

  CellChange get reversed => CellChange(
    cell: cell,
    oldDigit: newDigit,
    newDigit: oldDigit,
    oldNotes: newNotes,
    newNotes: oldNotes,
  );
}

/// Everything that one undo reverts.
typedef Move = List<CellChange>;

/// An unchangeable snapshot of a game: all a screen needs to draw it.
class GameState {
  GameState({
    required this.givens,
    required this.solution,
    required List<int> digits,
    required List<int> notes,
    required List<int> wrongTries,
    required this.hintsUsed,
    required this.elapsed,
    required List<Move> undoStack,
    required List<Move> redoStack,
  }) : digits = List.unmodifiable(digits),
       notes = List.unmodifiable(notes),
       wrongTries = List.unmodifiable(wrongTries),
       undoStack = List.unmodifiable(undoStack),
       redoStack = List.unmodifiable(redoStack);

  /// The untouched start of a level.
  factory GameState.initial({required Grid givens, required Grid solution}) {
    if (!solution.isSolved) {
      throw ArgumentError.value(solution, 'solution', 'not a solved grid');
    }
    for (var cell = 0; cell < cellCount; cell++) {
      if (givens[cell] != 0 && givens[cell] != solution[cell]) {
        throw ArgumentError.value(givens, 'givens', 'do not match solution');
      }
    }
    return GameState(
      givens: givens,
      solution: solution,
      digits: givens.cells,
      notes: List.filled(cellCount, 0),
      wrongTries: List.filled(cellCount, 0),
      hintsUsed: 0,
      elapsed: Duration.zero,
      undoStack: const [],
      redoStack: const [],
    );
  }

  static const maxMistakes = 3;
  static const maxHints = 3;

  final Grid givens;
  final Grid solution;

  /// The digit in each cell, right or wrong; 0 when empty.
  final List<int> digits;

  /// Notes per cell as a bit mask. A cell holding a wrong digit keeps its
  /// notes, so that they return when the digit is erased.
  final List<int> notes;

  /// Every wrong digit entered so far, per cell, as a bit mask. Survives undo
  /// and erasing, so each one counts as a mistake exactly once.
  final List<int> wrongTries;

  final int hintsUsed;

  /// Time spent actively playing.
  final Duration elapsed;

  /// Moves that can be undone and redone, the next one last.
  final List<Move> undoStack;
  final List<Move> redoStack;

  int get mistakes => wrongTries.fold(0, (sum, mask) => sum + bitCount[mask]);

  int get hintsLeft => maxHints - hintsUsed;

  late final GameStatus status = mistakes >= maxMistakes
      ? GameStatus.lost
      : [for (var i = 0; i < cellCount; i++) i].every(isCorrect)
      ? GameStatus.won
      : GameStatus.playing;

  bool get isPlaying => status == GameStatus.playing;
  bool get canUndo => isPlaying && undoStack.isNotEmpty;
  bool get canRedo => isPlaying && redoStack.isNotEmpty;

  /// Whether nothing has been done yet, apart from time passing.
  bool get isUntouched =>
      undoStack.isEmpty &&
      redoStack.isEmpty &&
      mistakes == 0 &&
      hintsUsed == 0 &&
      Grid(digits) == givens &&
      notes.every((mask) => mask == 0);

  bool isGiven(int cell) => givens[cell] != 0;

  /// Correct cells, clues included, are locked against changes.
  bool isCorrect(int cell) => digits[cell] == solution[cell];

  bool isWrong(int cell) => digits[cell] != 0 && !isCorrect(cell);

  bool hasNote(int cell, int digit) =>
      digits[cell] == 0 && notes[cell] & 1 << (digit - 1) != 0;

  /// How many of [digit] still have to be placed correctly.
  int remaining(int digit) => [
    for (var cell = 0; cell < cellCount; cell++)
      if (solution[cell] == digit && !isCorrect(cell)) cell,
  ].length;

  GameState copyWith({
    List<int>? digits,
    List<int>? notes,
    List<int>? wrongTries,
    int? hintsUsed,
    Duration? elapsed,
    List<Move>? undoStack,
    List<Move>? redoStack,
  }) => GameState(
    givens: givens,
    solution: solution,
    digits: digits ?? this.digits,
    notes: notes ?? this.notes,
    wrongTries: wrongTries ?? this.wrongTries,
    hintsUsed: hintsUsed ?? this.hintsUsed,
    elapsed: elapsed ?? this.elapsed,
    undoStack: undoStack ?? this.undoStack,
    redoStack: redoStack ?? this.redoStack,
  );

  /// This state with [move] made on the board. Leaves the undo history alone.
  GameState withMove(Move move) {
    final newDigits = List.of(digits);
    final newNotes = List.of(notes);
    for (final change in move) {
      newDigits[change.cell] = change.newDigit;
      newNotes[change.cell] = change.newNotes;
    }
    return copyWith(digits: newDigits, notes: newNotes);
  }
}
