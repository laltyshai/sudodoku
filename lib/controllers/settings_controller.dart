import 'package:flutter/foundation.dart';

import '../data/settings_store.dart';

enum ThemeChoice { system, light, dark }

class SettingsController extends ChangeNotifier {
  SettingsController._(this._store, this._values);

  static Future<SettingsController> load(SettingsStore store) async =>
      SettingsController._(store, await store.loadSettings());

  final SettingsStore _store;
  final Map<String, String> _values;

  ThemeChoice get theme =>
      ThemeChoice.values.asNameMap()[_values['theme']] ?? ThemeChoice.system;
  set theme(ThemeChoice value) => _set('theme', value.name);

  bool get showTimer => _isOn('showTimer', orElse: true);
  set showTimer(bool value) => _set('showTimer', '$value');

  /// Marks every cell with the same digit as the selected one.
  bool get highlightSame => _isOn('highlightSame', orElse: true);
  set highlightSame(bool value) => _set('highlightSame', '$value');

  /// For trying levels during development; always off in release builds.
  bool get unlockAll => kDebugMode && _isOn('unlockAll', orElse: false);
  set unlockAll(bool value) => _set('unlockAll', '$value');

  bool _isOn(String key, {required bool orElse}) =>
      bool.tryParse(_values[key] ?? '') ?? orElse;

  void _set(String key, String value) {
    if (_values[key] == value) return;
    _values[key] = value;
    _store.saveSetting(key, value);
    notifyListeners();
  }
}
