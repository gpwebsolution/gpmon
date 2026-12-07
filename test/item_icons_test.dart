import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('todo item tem ícone no bundle', () async {
    expect(Data.items, isNotEmpty);
    final paths = <String>{};
    for (final item in Data.items.values) {
      expect(item.iconAsset, 'assets/images/items/${item.id}.png');
      expect(paths.add(item.iconAsset), isTrue,
          reason: 'ícone duplicado para ${item.id}');
      final data = await rootBundle.load(item.iconAsset);
      expect(data.lengthInBytes, greaterThan(0), reason: item.id);
    }
  });

  test('as oito insígnias têm nome e ícone', () async {
    expect(badgeNames.length, 8);
    for (var i = 0; i < badgeNames.length; i++) {
      expect(badgeNames[i], isNotEmpty);
      final data = await rootBundle.load(badgeIconAsset(i));
      expect(data.lengthInBytes, greaterThan(0), reason: 'badge $i');
    }
  });

  test('SaveSlotInfo lê insígnias como bitmask', () {
    const info = SaveSlotInfo(
      slot: 0,
      playerName: 'JOGADOR',
      badges: 0x5,
      playTimeSeconds: 0,
      seen: 0,
      owned: 0,
      teamSize: 0,
      money: 0,
      savedAt: 0,
    );
    expect(info.badgeCount, 2);
    expect(info.hasBadge(0), isTrue);
    expect(info.hasBadge(1), isFalse);
    expect(info.hasBadge(2), isTrue);
  });

  test('categorias principais apontam para ícones próprios', () {
    expect(Data.items['ball']!.isBall, isTrue);
    expect(Data.items['ball_master']!.iconAsset,
        'assets/images/items/ball_master.png');
    expect(Data.items['item_tm01']!.isTm, isTrue);
    expect(Data.items['item_tm01']!.iconAsset,
        'assets/images/items/item_tm01.png');
    expect(Data.items['fire_stone']!.isStone, isTrue);
    expect(Data.items['chave_vila']!.isKey, isTrue);
  });
}
