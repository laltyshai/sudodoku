# Saved data

Progress is kept in an SQLite database in the app's private folder, using [drift](https://drift.simonbinder.eu/).

| Table | One row per | Contents |
|---|---|---|
| `level_results` | Level won or lost at least once | Wins, losses, best time, time of first win |
| `saved_games` | Unfinished level | The game as one line of text |
| `win_days` | Local date with a win | `yyyy-MM-dd` |
| `settings` | Changed preference | Name and value |

## When it saves

- After every move, and when pausing or leaving the app.
- Every 10 seconds while playing. If the app is killed, every completed save is kept and at most about 10 seconds of time are lost.
- A win or loss updates the result, the streak day and the unfinished game together, or not at all.

A level that was only opened for a moment, without any move, is not saved.

A damaged saved game is ignored, and its level starts afresh.

## Saved-game format

`encodeGame` writes nine fields separated by `|`:

| Field | Content |
|---|---|
| 1 | Version, `v1` |
| 2 | The 81 clues, `0` for empty |
| 3 | The 81 current digits |
| 4 | Notes: two base-36 characters per cell |
| 5 | Wrong digits tried: two base-36 characters per cell |
| 6 | Hints used |
| 7 | Time in milliseconds |
| 8, 9 | Undo and redo moves, separated by `.` |

In fields 4 and 5, each number is a set of digits: digit 1 adds 1, digit 2 adds 2, digit 3 adds 4, and so on up to 256.

Each changed cell in a move takes eight characters: cell number (2), old digit, new digit, old notes (2), new notes (2).

`decodeGame` rejects damaged text, games from another level and games the rules could not have produced.

## Changing things safely

Once the app is released:

- **Tables:** raise `schemaVersion` in `database.dart` and add a migration.
- **Saved-game format:** use a new version such as `v2`, and keep reading `v1`.
