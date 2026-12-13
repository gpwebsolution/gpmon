import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/data/gen1_loader.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/world/render_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GameData data;

  setUpAll(() async {
    data = await Gen1DataLoader().load();
    await Maps.loadGen1();
  });

  test('carrega os 222 mapas reais com tileset de 866 tiles', () {
    expect(Maps.all.length, 222);
    final pallet = Maps.get('pallet_town');
    expect(pallet.width, 20);
    expect(pallet.height, 18);
    expect(pallet.tileCount, 866);
    expect(pallet.tilesetImage, 'gen1.png');
    expect(pallet.tilesetColumns, 64);
    expect(pallet.ground.length, pallet.width * pallet.height);
    expect(pallet.collision.length, pallet.width * pallet.height);
  });

  test('warps apontam para mapas existentes', () {
    for (final map in Maps.all.values) {
      for (final warp in map.warps) {
        expect(Maps.all.containsKey(warp.toMap), isTrue,
            reason: '${map.id} → ${warp.toMap}');
      }
    }
  });

  test('encontros, itens e treinadores cruzam com os dados Gen 1', () {
    final trainerIds = {
      for (final map in Maps.all.values)
        for (final npc in map.npcs)
          if (npc.trainerId != null) npc.trainerId!,
    };
    expect(trainerIds, isNotEmpty);
    for (final id in trainerIds) {
      expect(data.trainers.containsKey(id), isTrue, reason: id);
    }

    var encounterMaps = 0;
    var itemObjects = 0;
    for (final map in Maps.all.values) {
      final encounterId = map.encounterId;
      if (encounterId != null) {
        encounterMaps++;
        expect(data.encounters.containsKey(encounterId), isTrue,
            reason: '${map.id}: $encounterId');
      }
      for (final item in map.items) {
        itemObjects++;
        expect(data.items.containsKey(item.itemId), isTrue,
            reason: '${map.id}: ${item.itemId}');
      }
    }
    expect(encounterMaps, greaterThan(30));
    expect(itemObjects, greaterThan(100));

    var staticEncounters = 0;
    for (final map in Maps.all.values) {
      for (final npc in map.npcs) {
        final species = npc.properties['staticSpecies'];
        if (species is String) {
          staticEncounters++;
          expect(data.species.containsKey(species), isTrue,
              reason: '${map.id}: $species');
        }
      }
    }
    expect(staticEncounters, 12);

    var shops = 0;
    var nurses = 0;
    for (final map in Maps.all.values) {
      for (final npc in map.npcs) {
        if (npc.role == NpcRole.shop) {
          shops++;
          final shopId = npc.properties['shopId']?.toString();
          expect(shopId, isNotNull, reason: '${map.id}: ${npc.id}');
          expect(data.shops.containsKey(shopId), isTrue,
              reason: '${map.id}: $shopId');
        } else if (npc.role == NpcRole.nurse) {
          nurses++;
        }
      }
    }
    expect(shops, 14);
    expect(nurses, 13);
  });

  test('NPCs e placas usam a tradução pt-BR', () {
    final mart = Maps.get('viridian_mart');
    final youngster = mart.npcs.firstWhere(
      (n) => n.id.contains('youngster'),
    );
    expect(youngster.lines.join('\n'), contains('loja'));

    final sign = Maps.get('pallet_town').signs.values.firstWhere(
          (text) => text.isNotEmpty,
          orElse: () => '',
        );
    expect(sign, isNotEmpty);
  });

  test('cache de render usa colunas do atlas', () {
    final pallet = Maps.get('pallet_town');
    final cache = MapRenderCache.build(pallet);
    expect(cache.source(0), const Rect.fromLTWH(0, 0, 16, 16));
    expect(cache.source(64), const Rect.fromLTWH(0, 16, 16, 16));
    expect(cache.source(65), const Rect.fromLTWH(16, 16, 16, 16));
  });
}
