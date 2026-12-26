# Sudodoku

An offline sudoku app with fixed, numbered levels, built with Flutter.

- **No internet needed.** Levels and progress live on the device.
- **Levels never change.** Level 137 is the same puzzle for everyone, forever. New levels are only ever added after the last one.
- **Your progress is yours.** Export it to a CSV file and import it on another device.
- **No guessing.** Every puzzle has one solution and can be solved with logic.

## Status

The app is playable with 40 draft levels, 10 of each difficulty. The real 2000 levels come later, so progress made now will not carry over. See the [roadmap](docs/roadmap.md).

## Getting started

You need [Flutter](https://docs.flutter.dev/get-started/install) with Dart 3.14 or newer.

```
flutter pub get
flutter run
```

Android is the main target. The web version cannot save progress yet, because the database needs extra setup there.

## Tests

The logic package and the app have separate tests:

```
cd packages/sudoku_core
dart test
```

```
flutter test
```

After changing the tables in `lib/data/database.dart`, regenerate the database code:

```
dart run build_runner build
```

## Project layout

| Folder | Contents |
|---|---|
| `packages/sudoku_core/` | All sudoku rules and logic, in pure Dart |
| `lib/data/` | The database and files |
| `lib/controllers/` | The link between logic, saving and screens |
| `lib/ui/` | Screens, widgets and theme |
| `assets/` | The levels |
| `tool/` | Commands for development |
| `docs/` | How it works and why |

## Documentation

- [Architecture](docs/architecture.md): the layers, and where new code belongs
- [Game rules](docs/game-rules.md): mistakes, hints, undo, timer and streak
- [Levels](docs/levels.md): how puzzles are made, graded and kept unchanged
- [Saved data](docs/saved-data.md): the database and the saved-game format
- [Roadmap](docs/roadmap.md): what is done and what comes next
