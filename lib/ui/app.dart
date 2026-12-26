import 'package:material_ui/material_ui.dart';

import '../controllers/progress_controller.dart';
import '../controllers/settings_controller.dart';
import '../controllers/transfer_controller.dart';
import '../data/progress_store.dart';
import 'screens/levels_screen.dart';
import 'theme.dart';

class SudodokuApp extends StatelessWidget {
  const SudodokuApp({
    super.key,
    required this.store,
    required this.progress,
    required this.settings,
    required this.transfer,
  });

  final ProgressStore store;
  final ProgressController progress;
  final SettingsController settings;
  final TransferController transfer;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: settings,
    builder: (context, home) => MaterialApp(
      title: 'Sudodoku',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: switch (settings.theme) {
        ThemeChoice.system => ThemeMode.system,
        ThemeChoice.light => ThemeMode.light,
        ThemeChoice.dark => ThemeMode.dark,
      },
      home: home,
    ),
    child: LevelsScreen(
      store: store,
      progress: progress,
      settings: settings,
      transfer: transfer,
    ),
  );
}
