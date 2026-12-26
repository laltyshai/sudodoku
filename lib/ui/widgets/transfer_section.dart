import 'package:material_ui/material_ui.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../../controllers/transfer_controller.dart';
import '../format.dart';
import 'confirm.dart';

/// The settings for exporting, importing and restoring progress.
class TransferSection extends StatefulWidget {
  const TransferSection({super.key, required this.transfer});

  final TransferController transfer;

  @override
  State<TransferSection> createState() => _TransferSectionState();
}

class _TransferSectionState extends State<TransferSection> {
  var _busy = false;

  /// Runs [action], one at a time, and explains when it fails.
  Future<void> _run(String failure, Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } on FormatException catch (e) {
      await _showProblem(failure, e.message);
    } catch (e) {
      debugPrint('$failure: $e');
      await _showProblem(failure, 'Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _export() => _run('Could not export', () async {
    if (await widget.transfer.export()) _say('Progress exported');
  });

  Future<void> _import() =>
      _run('Could not import. Nothing was changed.', () async {
        final preview = await widget.transfer.openFile();
        if (preview == null || !mounted) return;
        final merge = await showDialog<bool>(
          context: context,
          builder: (_) => _ImportDialog(preview: preview),
        );
        if (merge == null) return;
        await (merge
            ? widget.transfer.merge(preview)
            : widget.transfer.replace(preview));
        _say('Progress imported');
      });

  Future<void> _restore() =>
      _run('Could not restore. Nothing was changed.', () async {
        final preview = await widget.transfer.openBackup();
        if (!mounted) return;
        if (preview == null) {
          _say('There is no backup yet');
          return;
        }
        final confirmed = await confirm(
          context,
          title: 'Restore the backup?',
          message:
              'Backup: ${_describe(preview.file)}\n\n'
              'On this device: ${_describe(preview.device)}\n\n'
              'The backup replaces the progress on this device, which becomes '
              'the new backup.',
          action: 'Restore',
        );
        if (!confirmed) return;
        await widget.transfer.replace(preview);
        _say('Backup restored');
      });

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showProblem(String title, String message) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        title: const Text('Export progress'),
        subtitle: const Text('Save it as a CSV file'),
        enabled: !_busy,
        onTap: _export,
      ),
      ListTile(
        title: const Text('Import progress'),
        subtitle: const Text('From an exported CSV file'),
        enabled: !_busy,
        onTap: _import,
      ),
      ListTile(
        title: const Text('Restore backup'),
        subtitle: const Text('Made automatically before each import'),
        enabled: !_busy,
        onTap: _restore,
      ),
    ],
  );
}

/// Shows what a file holds. Closes with true to merge, false to replace and
/// null to cancel.
class _ImportDialog extends StatelessWidget {
  const _ImportDialog({required this.preview});

  final ImportPreview preview;

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Import progress?'),
    content: Text(
      'In the file: ${_describe(preview.file)}\n\n'
      'On this device: ${_describe(preview.device)}\n\n'
      'Merge keeps the best of both. Replace removes the progress on this '
      'device first. A backup is made either way.',
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Replace'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, true),
        child: const Text('Merge'),
      ),
    ],
  );
}

String _describe(Progress progress) => progress.isEmpty
    ? 'no progress.'
    : '${formatCount(progress.completedLevels, 'completed level')}, '
          '${formatCount(progress.games.length, 'unfinished game')}, '
          '${formatCount(progress.winDays.length, 'day')} with a win.';
