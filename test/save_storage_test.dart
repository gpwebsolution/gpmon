import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/save_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('SharedPreferencesSaveStorage grava, lê, lista e apaga', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = SharedPreferencesSaveStorage();

    expect(await storage.read('slot0'), isNull);
    expect(await storage.readBackup('slot0'), isNull);

    await storage.write('slot0', 'A');
    await storage.write('slot1', 'B');
    expect(await storage.read('slot0'), 'A');
    expect(await storage.keys(), containsAll(['slot0', 'slot1']));

    await storage.delete('slot0');
    expect(await storage.read('slot0'), isNull);
  });

  test('FileSaveStorage grava atômico, lista e usa backup', () async {
    final dir = Directory.systemTemp.createTempSync('gpmon_storage_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final storage = FileSaveStorage(dir);

    expect(await storage.read('slot'), isNull);
    expect(await storage.readBackup('slot'), isNull);
    expect(await storage.keys(), isEmpty);

    await storage.write('slot', 'v1');
    await storage.write('slot', 'v2');
    expect(await storage.read('slot'), 'v2');
    expect(await storage.readBackup('slot'), 'v1');
    expect(await storage.keys(), ['slot']);
    expect(File('${dir.path}/slot.tmp').existsSync(), isFalse);

    // Sem o principal, a leitura cai no backup.
    File('${dir.path}/slot.json').deleteSync();
    expect(await storage.read('slot'), 'v1');

    await storage.delete('slot');
    expect(await storage.read('slot'), isNull);
    expect(await storage.readBackup('slot'), isNull);
    expect(await storage.keys(), isEmpty);
  });

  test('MemorySaveStorage guarda a versão anterior como backup', () async {
    final storage = MemorySaveStorage();
    await storage.write('slot', 'v1');
    expect(await storage.readBackup('slot'), isNull);
    await storage.write('slot', 'v2');
    expect(await storage.read('slot'), 'v2');
    expect(await storage.readBackup('slot'), 'v1');
    expect(await storage.keys(), ['slot']);
    await storage.delete('slot');
    expect(await storage.read('slot'), isNull);
    expect(await storage.keys(), isEmpty);
  });
}
