import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../controllers/progress_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../controllers/transfer_controller.dart';
import '../widgets/confirm.dart';
import '../widgets/transfer_section.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.transfer,
    required this.progress,
  });

  final SettingsController settings;
  final TransferController transfer;
  final ProgressController progress;

  Future<void> _reset(BuildContext context) async {
    final confirmed = await confirm(
      context,
      title: 'Delete all progress?',
      message:
          'Results, best times, unfinished games and your streak will be '
          'deleted. This cannot be undone.',
      action: 'Delete',
    );
    if (!confirmed) return;
    await progress.reset();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Progress deleted')));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListenableBuilder(
      listenable: settings,
      builder: (context, _) => ListView(
        children: [
          const ListTile(title: Text('Theme')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton(
              segments: const [
                ButtonSegment(value: ThemeChoice.system, label: Text('System')),
                ButtonSegment(value: ThemeChoice.light, label: Text('Light')),
                ButtonSegment(value: ThemeChoice.dark, label: Text('Dark')),
              ],
              selected: {settings.theme},
              onSelectionChanged: (choice) => settings.theme = choice.single,
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            title: const Text('Show timer'),
            subtitle: const Text('Time is always counted'),
            value: settings.showTimer,
            onChanged: (value) => settings.showTimer = value,
          ),
          SwitchListTile(
            title: const Text('Highlight matching digits'),
            value: settings.highlightSame,
            onChanged: (value) => settings.highlightSame = value,
          ),
          if (kDebugMode)
            SwitchListTile(
              title: const Text('Unlock all levels'),
              subtitle: const Text('Only in development builds'),
              value: settings.unlockAll,
              onChanged: (value) => settings.unlockAll = value,
            ),
          const Divider(),
          TransferSection(transfer: transfer),
          const Divider(),
          ListTile(
            title: const Text('Delete all progress'),
            textColor: Theme.of(context).colorScheme.error,
            onTap: () => _reset(context),
          ),
        ],
      ),
    ),
  );
}
