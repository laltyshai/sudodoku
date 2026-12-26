import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sudodoku/data/backup_store.dart';

void main() {
  test('keeps the latest backup, also for the next start', () async {
    final folder = await Directory.systemTemp.createTemp('sudodoku_backup');
    addTearDown(() => folder.delete(recursive: true));
    FileBackupStore start() => FileBackupStore(() async => folder);

    expect(await start().read(), isNull);
    await start().write('first');
    await start().write('second');
    expect(await start().read(), 'second');
    expect(folder.listSync(), hasLength(1));
  });
}
