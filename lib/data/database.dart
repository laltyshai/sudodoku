import 'package:drift/drift.dart';

part 'database.g.dart';

/// One row per level that was won or lost at least once.
@DataClassName('LevelResultRow')
class LevelResults extends Table {
  IntColumn get level => integer()();
  IntColumn get wins => integer()();
  IntColumn get losses => integer()();
  IntColumn get bestTimeMs => integer().nullable()();

  /// Milliseconds since 1970, UTC.
  IntColumn get firstWonAtMs => integer().nullable()();

  @override
  Set<Column> get primaryKey => {level};
}

/// Unfinished games, one per level, in the `encodeGame` format.
class SavedGames extends Table {
  IntColumn get level => integer()();
  TextColumn get data => text()();

  @override
  Set<Column> get primaryKey => {level};
}

/// Local dates (`yyyy-MM-dd`) with at least one win.
class WinDays extends Table {
  TextColumn get day => text()();

  @override
  Set<Column> get primaryKey => {day};
}

/// The player's preferences.
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// After the first release, every change to the tables needs a higher
/// [schemaVersion] and a migration, or players lose their progress.
@DriftDatabase(tables: [LevelResults, SavedGames, WinDays, Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;
}
