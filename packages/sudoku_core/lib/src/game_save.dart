import 'game_state.dart';
import 'geometry.dart';
import 'grid.dart';

const _version = 'v1';

/// Turns a game into one line of text for [decodeGame].
///
/// Uses only letters, digits, `|` and `.`, so it fits in a CSV field without
/// quoting. The fields are: version, clues, digits, notes, wrong tries, hints
/// used, elapsed milliseconds, undo moves, redo moves.
String encodeGame(GameState state, {bool includeHistory = true}) => [
  _version,
  state.givens,
  state.digits.join(),
  state.notes.map(_pair).join(),
  state.wrongTries.map(_pair).join(),
  state.hintsUsed,
  state.elapsed.inMilliseconds,
  includeHistory ? state.undoStack.map(_encodeMove).join('.') : '',
  includeHistory ? state.redoStack.map(_encodeMove).join('.') : '',
].join('|');

/// Reads a game saved for the level with these [givens] and [solution].
///
/// Throws a [FormatException] for text that is damaged, belongs to another
/// level or describes a game that the rules could not have produced.
GameState decodeGame(
  String text, {
  required Grid givens,
  required Grid solution,
}) {
  final fields = text.split('|');
  _check(fields.first == _version, 'unknown version');
  _check(fields.length == 9, 'wrong number of fields');
  _check(fields[1] == givens.toString(), 'made for another level');
  _check(RegExp(r'^[0-9]{81}$').hasMatch(fields[2]), 'bad digits');
  _check(RegExp(r'^[0-9]$').hasMatch(fields[5]), 'bad hint count');
  _check(RegExp(r'^[0-9]{1,12}$').hasMatch(fields[6]), 'bad time');

  final state = GameState.initial(givens: givens, solution: solution).copyWith(
    digits: Grid.parse(fields[2]).cells,
    notes: _decodeMasks(fields[3]),
    wrongTries: _decodeMasks(fields[4]),
    hintsUsed: int.parse(fields[5]),
    elapsed: Duration(milliseconds: int.parse(fields[6])),
    undoStack: _decodeMoves(fields[7]),
    redoStack: _decodeMoves(fields[8]),
  );

  _check(state.hintsUsed <= GameState.maxHints, 'too many hints');
  _check(state.mistakes <= GameState.maxMistakes, 'too many mistakes');
  for (var cell = 0; cell < cellCount; cell++) {
    _check(
      state.wrongTries[cell] & 1 << (solution[cell] - 1) == 0,
      'correct digit marked as wrong',
    );
  }
  _checkBoard(state);
  _checkHistory(state, [
    for (final move in state.undoStack)
      [for (final change in move) change.reversed],
  ]);
  _checkHistory(state, state.redoStack);
  return state;
}

/// Plays [moves] from the last to the first, checking each board on the way.
void _checkHistory(GameState state, List<Move> moves) {
  for (final move in moves.reversed) {
    for (final change in move) {
      _check(
        state.digits[change.cell] == change.oldDigit &&
            state.notes[change.cell] == change.oldNotes,
        'history does not match the board',
      );
    }
    state = state.withMove(move);
    _checkBoard(state);
  }
}

void _checkBoard(GameState state) {
  for (var cell = 0; cell < cellCount; cell++) {
    if (state.isCorrect(cell)) {
      _check(state.notes[cell] == 0, 'notes in a solved cell');
    } else {
      _check(!state.isGiven(cell), 'clue changed');
      final digit = state.digits[cell];
      _check(
        digit == 0 || state.wrongTries[cell] & 1 << (digit - 1) != 0,
        'uncounted mistake',
      );
    }
  }
}

/// Two base-36 characters, enough for a cell number or a digit mask.
String _pair(int value) => value.toRadixString(36).padLeft(2, '0');

String _encodeMove(Move move) => [
  for (final change in move)
    '${_pair(change.cell)}${change.oldDigit}${change.newDigit}'
        '${_pair(change.oldNotes)}${_pair(change.newNotes)}',
].join();

List<int> _decodeMasks(String text) {
  _check(RegExp(r'^[0-9a-z]{162}$').hasMatch(text), 'bad cell data');
  return [for (var i = 0; i < 162; i += 2) _decodePair(text, i, allDigits)];
}

List<Move> _decodeMoves(String text) => text.isEmpty
    ? const []
    : [for (final move in text.split('.')) _decodeMove(move)];

Move _decodeMove(String text) {
  _check(
    RegExp(r'^([0-9a-z]{2}[0-9]{2}[0-9a-z]{4})+$').hasMatch(text),
    'bad move',
  );
  return [
    for (var i = 0; i < text.length; i += 8)
      CellChange(
        cell: _decodePair(text, i, cellCount - 1),
        oldDigit: int.parse(text[i + 2]),
        newDigit: int.parse(text[i + 3]),
        oldNotes: _decodePair(text, i + 4, allDigits),
        newNotes: _decodePair(text, i + 6, allDigits),
      ),
  ];
}

int _decodePair(String text, int start, int max) {
  final value = int.parse(text.substring(start, start + 2), radix: 36);
  _check(value <= max, 'value out of range');
  return value;
}

void _check(bool condition, String problem) {
  if (!condition) throw FormatException('Saved game: $problem');
}
