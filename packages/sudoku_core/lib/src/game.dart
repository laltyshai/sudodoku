import 'game_state.dart';
import 'geometry.dart';
import 'grid.dart';

/// Plays one level. Every action returns whether it changed anything; actions
/// that the rules do not allow are ignored.
class Game {
  Game({required Grid givens, required Grid solution})
    : _state = GameState.initial(givens: givens, solution: solution);

  /// Continues from an earlier [state].
  Game.resume(GameState state) : _state = state;

  GameState _state;
  GameState get state => _state;

  /// Puts [digit] in [cell]. A digit that is wrong for the cell stays visible
  /// and counts as a mistake the first time it is tried there.
  bool enterDigit(int cell, int digit) {
    _checkDigit(digit);
    if (!_canEdit(cell) || _state.digits[cell] == digit) return false;
    if (digit == _state.solution[cell]) {
      _makeMove(_placeCorrect(cell));
      return true;
    }
    final tries = List.of(_state.wrongTries);
    tries[cell] |= _bit(digit);
    _makeMove([_change(cell, digit: digit)]);
    _state = _state.copyWith(wrongTries: tries);
    return true;
  }

  /// Adds or removes a note. Only empty cells take notes.
  bool toggleNote(int cell, int digit) {
    _checkDigit(digit);
    if (!_canEdit(cell) || _state.digits[cell] != 0) return false;
    _makeMove([_change(cell, notes: _state.notes[cell] ^ _bit(digit))]);
    return true;
  }

  /// Removes a wrong digit, or the notes when the cell has no digit.
  bool erase(int cell) {
    if (!_canEdit(cell)) return false;
    if (_state.digits[cell] != 0) {
      _makeMove([_change(cell, digit: 0)]);
    } else if (_state.notes[cell] != 0) {
      _makeMove([_change(cell, notes: 0)]);
    } else {
      return false;
    }
    return true;
  }

  /// Fills [cell] with its correct digit, using up a hint for good.
  bool hint(int cell) {
    if (!_canEdit(cell) || _state.hintsLeft <= 0) return false;
    _makeMove(_placeCorrect(cell));
    _state = _state.copyWith(hintsUsed: _state.hintsUsed + 1);
    return true;
  }

  /// Reverts the board by one move. Mistakes, hints and time stay as they are.
  bool undo() {
    if (!_state.canUndo) return false;
    final move = _state.undoStack.last;
    _state = _state
        .withMove([for (final change in move) change.reversed])
        .copyWith(
          undoStack: _state.undoStack.sublist(0, _state.undoStack.length - 1),
          redoStack: [..._state.redoStack, move],
        );
    return true;
  }

  bool redo() {
    if (!_state.canRedo) return false;
    final move = _state.redoStack.last;
    _state = _state
        .withMove(move)
        .copyWith(
          undoStack: [..._state.undoStack, move],
          redoStack: _state.redoStack.sublist(0, _state.redoStack.length - 1),
        );
    return true;
  }

  /// Starts the level over, also after winning or losing.
  void restart() => _state = GameState.initial(
    givens: _state.givens,
    solution: _state.solution,
  );

  /// Adds active playing time. A finished game keeps its final time.
  bool addTime(Duration time) {
    if (time.isNegative) {
      throw ArgumentError.value(time, 'time', 'must not be negative');
    }
    if (!_state.isPlaying || time == Duration.zero) return false;
    _state = _state.copyWith(elapsed: _state.elapsed + time);
    return true;
  }

  bool _canEdit(int cell) {
    RangeError.checkValueInInterval(cell, 0, cellCount - 1, 'cell');
    return _state.isPlaying && !_state.isCorrect(cell);
  }

  static void _checkDigit(int digit) =>
      RangeError.checkValueInInterval(digit, 1, 9, 'digit');

  static int _bit(int digit) => 1 << (digit - 1);

  void _makeMove(Move move) => _state = _state
      .withMove(move)
      .copyWith(undoStack: [..._state.undoStack, move], redoStack: const []);

  /// Also clears the cell's own notes and that digit from its peers' notes.
  Move _placeCorrect(int cell) {
    final digit = _state.solution[cell];
    return [
      _change(cell, digit: digit, notes: 0),
      for (final peer in peers[cell])
        if (_state.notes[peer] & _bit(digit) != 0)
          _change(peer, notes: _state.notes[peer] & ~_bit(digit)),
    ];
  }

  CellChange _change(int cell, {int? digit, int? notes}) => CellChange(
    cell: cell,
    oldDigit: _state.digits[cell],
    newDigit: digit ?? _state.digits[cell],
    oldNotes: _state.notes[cell],
    newNotes: notes ?? _state.notes[cell],
  );
}
