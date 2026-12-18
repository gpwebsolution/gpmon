import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/world_game.dart';
import 'package:gpmon/ui/fx/atlas.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
    await FxAtlas.load();
  });

  test('todo NPC tem sprite próprio no atlas', () {
    final sprites = <String>{};
    for (final map in Maps.all.values) {
      for (final npc in map.npcs) {
        if (npc.sprite == 'static') continue;
        expect(FxAtlas.maybe('world_${npc.sprite}'), isNotNull,
            reason: '${map.id}/${npc.id} usa ${npc.sprite}');
        sprites.add(npc.sprite);
      }
    }
    expect(sprites,
        containsAll(['nurse', 'prof', 'rival', 'trainer', 'villager']));
  });

  test('itens do chão têm ícone e respeitam a flag de coleta', () {
    for (final map in Maps.all.values) {
      for (final item in map.items) {
        final def = Data.items[item.itemId];
        expect(def, isNotNull, reason: '${map.id}/${item.itemId}');
        if (File(def!.iconAsset).existsSync()) {
          expect(File(def.iconAsset).lengthSync(), greaterThan(0),
              reason: def.iconAsset);
        }
        if (item.hidden) {
          expect(floorItemVisible(item, const {}), isFalse);
          if (item.flag != null) {
            expect(floorItemVisible(item, {item.flag!}), isFalse);
          }
        } else {
          expect(floorItemVisible(item, const {}), isTrue);
          if (item.flag != null) {
            expect(floorItemVisible(item, {item.flag!}), isFalse);
          }
        }
      }
    }
  });

  test('placa de pressão alterna entre solta e pressionada', () {
    expect(plateFrame(pressed: false, time: 0), 0);
    expect(plateFrame(pressed: false, time: 1), inInclusiveRange(0, 1));
    expect(plateFrame(pressed: true, time: 0), 2);
    expect(plateFrame(pressed: true, time: 0.5), 3);
    expect(floorItemBob(0, 2, 3).abs(), lessThanOrEqualTo(1));
    for (final map in Maps.all.values) {
      for (final trigger in map.triggers) {
        if (trigger.visual == 'plate') {
          expect(trigger.contains(trigger.x, trigger.y), isTrue);
        }
      }
    }
  });

  test('placas e itens têm arte no mundo', () {
    expect(FxAtlas.sprite('world_plate').frames, 4);
    expect(FxAtlas.sprite('world_sign').frames, 3);
    expect(FxAtlas.sprite('world_shop').frames, 12);
  });
}
