import 'database.dart';

/// Where preferences are kept, as plain names and values.
abstract interface class SettingsStore {
  Future<Map<String, String>> loadSettings();
  Future<void> saveSetting(String key, String value);
}

class DriftSettingsStore implements SettingsStore {
  DriftSettingsStore(this._db);

  final AppDatabase _db;

  @override
  Future<Map<String, String>> loadSettings() async => {
    for (final row in await _db.select(_db.settings).get()) row.key: row.value,
  };

  @override
  Future<void> saveSetting(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));
}
