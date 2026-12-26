import 'dart:convert';

import 'package:file_picker/file_picker.dart';

/// Lets the player choose where a file goes and which one to open.
abstract interface class FileDialogs {
  /// Returns false when the player cancels.
  Future<bool> save(String name, String text);

  /// The text of the chosen file, or null when the player cancels. Throws a
  /// [FormatException] for a file that is far too large to be an export.
  Future<String?> open();
}

/// The system's own dialogs. On Android they need no permission.
class SystemFileDialogs implements FileDialogs {
  static const _maxBytes = 10 * 1024 * 1024;

  @override
  Future<bool> save(String name, String text) async =>
      await FilePicker.saveFile(
        fileName: name,
        bytes: utf8.encode(text),
        mimeType: 'text/csv',
      ) !=
      null;

  @override
  Future<String?> open() async {
    // Phones do not agree on the type of CSV files, so filtering by type could
    // hide the right one. The contents are checked instead.
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    if ((await file.length() ?? 0) > _maxBytes) {
      throw const FormatException('This file is too large.');
    }
    return utf8.decode(await file.readAsBytes(), allowMalformed: true);
  }
}
