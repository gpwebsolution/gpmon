import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/oak_quest.dart';
import 'package:gpmon/game/save_storage.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('gpmon_fixture_');
    SaveService.storage = FileSaveStorage(dir);
  });

  tearDown(() {
    dir.deleteSync(recursive: true);
  });

  Future<void> installFixture(String name) async {
    final raw = File('test/fixtures/$name').readAsStringSync();
    final envelope = jsonDecode(raw) as Map<String, dynamic>;
    final state = envelope['state'] as Map<String, dynamic>;
    expect(
      envelope['checksum'],
      _fnv(jsonEncode(state)),
      reason: '$name: checksum estático precisa bater após o jsonEncode',
    );
    await SaveService.storage.write('gpmon_save_v2_slot0', raw);
  }

  test('fixture v6 migra para v11 preservando equipe, caixa e itens', () async {
    await installFixture('save_v6.json');
    SaveService.lastDiscardedSaveVersion = null;

    final loaded = await SaveService.load(slot: 0);
    expect(loaded, isNotNull);
    expect(loaded!.saveVersion, GameState.currentSaveVersion);
    expect(loaded.daycareMon, isNull);
    expect(loaded.playerName, 'FIXTURE6');
    expect(loaded.money, 1234);
    expect(loaded.items['poke_ball'], 5);
    expect(loaded.team.single.speciesId, 'bulbasaur');
    expect(loaded.boxes.first.single.speciesId, 'pidgey');
    expect(loaded.lastCenterMap, 'viridian_pokecenter');
    expect(loaded.lastCenterX, 5);
    expect(loaded.lastCenterY, 6);
    expect(
        loaded.flags,
        containsAll([
          'starter',
          'starter:bulbasaur',
          followedOakIntoLabFlag,
          oakAppearedInPalletFlag,
          oakGotStarterFlag,
        ]));
    expect(SaveService.lastDiscardedSaveVersion, isNull);
  });

  test('fixture v7 migra para v11 preservando dados', () async {
    await installFixture('save_v7.json');

    final loaded = await SaveService.load(slot: 0);
    expect(loaded, isNotNull);
    expect(loaded!.saveVersion, GameState.currentSaveVersion);
    expect(loaded.daycareMon, isNull);
    expect(loaded.playerName, 'FIXTURE7');
    expect(loaded.money, 4321);
    expect(loaded.badges, 3);
    expect(loaded.items['poke_ball'], 12);
    expect(loaded.team.single.speciesId, 'charmander');
    expect(loaded.lastCenterMap, 'cerulean_pokecenter');
    expect(loaded.lastCenterX, 6);
    expect(loaded.lastCenterY, 5);
    expect(loaded.flags, contains('starter:charmander'));
    expect(loaded.flags, contains(followedOakIntoLabFlag));
  });

  test('fixture com checksum adulterado é rejeitada', () async {
    final raw = File('test/fixtures/save_v7.json').readAsStringSync();
    final envelope = jsonDecode(raw) as Map<String, dynamic>;
    (envelope['state'] as Map<String, dynamic>)['money'] = 999999;
    await SaveService.storage.write(
      'gpmon_save_v2_slot0',
      jsonEncode(envelope),
    );
    expect(await SaveService.load(slot: 0), isNull);
  });
}

int _fnv(String text) {
  var hash = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return hash;
}
