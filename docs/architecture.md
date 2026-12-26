# Architecture

The app is split so that the design can change without touching the rules.

```
screens  ->  controllers  ->  sudoku_core
                  |
                  v
                 data     ->  sudoku_core
```

| Layer | Folder | Job | Must not |
|---|---|---|---|
| Logic | `packages/sudoku_core/` | Rules, solver, grader, generator, streak, saved-game and CSV formats | Use Flutter, files or the system clock |
| Data | `lib/data/` | Store and load progress | Decide any game rule |
| Controllers | `lib/controllers/` | Measure time, save after each change, tell screens to redraw | Contain widgets |
| Screens | `lib/ui/` | Draw the state and pass on taps | Contain rules or database code |

`sudoku_core` is a separate package that does not depend on Flutter.

## Main classes

- **`GameState`** is an unchangeable snapshot of a game. It has everything a screen needs to draw.
- **`Game`** applies actions such as `enterDigit` and `undo`. Each returns whether anything changed.
- **`GameController`** runs one level for a screen. It wraps a `Game`, runs the clock and saves.
- **`ProgressController`** holds the results of all levels, for the level list and statistics.
- **`SettingsController`** holds the player's preferences.
- **`TransferController`** exports, imports and backs up progress. `Progress` in `sudoku_core` holds what is moved and knows how to merge.
- **`FileDialogs`** and **`BackupStore`** are the interfaces to the system's file dialogs and the backup file.
- **`ProgressStore`** is the interface to saved progress. `DriftProgressStore` implements it with SQLite.
- **`Streak`** is worked out from the days with a win, and is never stored.

## Where does new code go?

- **A new look:** only `lib/ui/`. All colours start in `lib/ui/theme.dart`.
- **A new setting:** a getter and setter in `SettingsController`, then a row in `SettingsScreen`. No table change is needed.
- **A new rule or action:** `Game`, with a test, then one method in `GameController`.
- **Something new to remember:** a table in `database.dart` and a method in `ProgressStore`. See [saved data](saved-data.md) before changing tables.

## Choices worth knowing

- **The clock is separate from the board.** `GameController.elapsed` ticks every second without redrawing the board.
- **Writes are queued**, so an older save can never overwrite a newer one.
- **Time comes from a stopwatch**, not from the time of day, so changing the device clock does not affect it.
