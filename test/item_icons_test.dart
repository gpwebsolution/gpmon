import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('todo item resolve para um ícone existente ou fallback vazio', () async {
    expect(Data.items, isNotEmpty);
    for (final item in Data.items.values) {
      expect(item.iconAsset, startsWith('assets/images/items/'));
      expect(item.iconAsset, endsWith('.png'));
      if (item.iconAsset != 'assets/images/items/${item.id}.png') {
        final data = await rootBundle.load(item.iconAsset);
        expect(data.lengthInBytes, greaterThan(0), reason: item.id);
      }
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
    expect(Data.items['poke_ball']!.isBall, isTrue);
    expect(Data.items['master_ball']!.iconAsset,
        'assets/images/items/ball_master.png');
    expect(Data.items['tm01']!.isTm, isTrue);
    expect(Data.items['tm01']!.iconAsset, 'assets/images/items/item_tm01.png');
    expect(Data.items['fire_stone']!.isStone, isTrue);
    expect(Data.items['card_key']!.isKey, isTrue);
  });
}
