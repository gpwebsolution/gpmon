import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/data/gen1_loader.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/world/render_cache.dart';
import 'package:gpmon/game/world_game.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GameData data;

  setUpAll(() async {
    data = await Gen1DataLoader().load();
    await Maps.load();
  });

  test('carrega os 222 mapas reais com tileset de 869 tiles', () {
    expect(Maps.all.length, 222);
    final pallet = Maps.get('pallet_town');
    expect(pallet.bgm, 'bgm_pallettown');
    expect(Maps.get('route_1').bgm, 'bgm_world');
    expect(Maps.get('cerulean_city').bgm, 'bgm_cities2');
    expect(Maps.get('cerulean_cave_1f').bgm, 'bgm_dungeon1');
    expect(Maps.get('vermilion_gym').bgm, 'bgm_gym');
    expect(Maps.get('game_corner').bgm, 'bgm_gamecorner');
    expect(Maps.get('oaks_lab').bgm, 'bgm_oakslab');
    expect(Maps.get('pokemon_tower_1f').bgm, 'bgm_pokemontower');
    expect(Maps.get('silph_co_1f').bgm, 'bgm_silphco');
    expect(Maps.get('ss_anne_1f').bgm, 'bgm_ssanne');
    expect(Maps.get('safari_zone_center').bgm, 'bgm_safarizone');
    expect(Maps.get('pokemon_mansion_1f').bgm, 'bgm_cinnabarmansion');
    expect(pallet.width, 20);
    expect(pallet.height, 18);
    expect(pallet.tileCount, 869);
    expect(pallet.tilesetImage, 'gen1.png');
    expect(pallet.tilesetColumns, 64);
    expect(pallet.ground.length, pallet.width * pallet.height);
    expect(pallet.collision.length, pallet.width * pallet.height);
  });

  test('todos os mapas apontam para BGM existente no manifesto', () {
    final manifest = jsonDecode(
      File('assets/data/audio_manifest.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final ids = (manifest['entries'] as Map).keys.cast<String>().toSet();
    for (final map in Maps.all.values) {
      expect(ids.contains(map.bgm), isTrue,
          reason: '${map.id} usa BGM inexistente: ${map.bgm}');
    }
  });

  test('warps apontam para mapas existentes', () {
    for (final map in Maps.all.values) {
      for (final warp in map.warps) {
        expect(Maps.all.containsKey(warp.toMap), isTrue,
            reason: '${map.id} → ${warp.toMap}');
      }
    }
  });

  test('conexões de borda levam ao mapa e tile corretos', () {
    final pallet = Maps.get('pallet_town');
    final route1 = Maps.get('route_1');
    expect(pallet.isSolid(5, 0), isFalse);
    expect(route1.isSolid(5, 35), isFalse);
    expect(
      connectionEntry(
        target: route1,
        direction: 'north',
        offset: 0,
        x: 5,
        y: 0,
      ),
      (x: 5, y: 35),
    );

    final cerulean = Maps.get('cerulean_city');
    final route4 = Maps.get('route_4');
    final west = connectionEntry(
      target: route4,
      direction: 'west',
      offset: 4,
      x: 0,
      y: 10,
    );
    expect(west, (x: 89, y: 2));
    expect(cerulean.properties['connections'], isNotEmpty);

    expect(
      connectionEntry(
        target: route4,
        direction: 'west',
        offset: 4,
        x: 0,
        y: 1,
      ),
      isNull,
    );
  });

  test('conexões são simétricas entre os mapas', () {
    const opposite = {
      'north': 'south',
      'south': 'north',
      'east': 'west',
      'west': 'east',
    };
    var pairs = 0;
    for (final map in Maps.all.values) {
      final raw = map.properties['connections'];
      if (raw is! List) continue;
      for (final c in raw) {
        final direction = c['direction'] as String;
        final targetId = c['target'].toString().toLowerCase();
        final target = Maps.get(targetId);
        final offset = (c['offset'] as num?)?.toInt() ?? 0;

        final backRaw = target.properties['connections'];
        expect(backRaw, isA<List>(),
            reason: '${map.id} $direction → $targetId sem conexões');
        final back = (backRaw as List).whereType<Map>().firstWhere(
              (b) =>
                  b['direction'] == opposite[direction] &&
                  b['target'].toString().toLowerCase() == map.id,
              orElse: () => throw StateError(
                  '${map.id} $direction → $targetId sem caminho de volta'),
            );
        expect((back['offset'] as num?)?.toInt() ?? 0, -offset,
            reason: 'offset de ${map.id} $direction ↔ $targetId');
        pairs++;
      }
    }
    expect(pairs, 78, reason: '36 mapas com borda, ida e volta');
  });

  test('conexões com borda aberta entram em tile pisável no destino', () {
    var checked = 0;
    var blockedByWaterOrLedge = 0;
    for (final map in Maps.all.values) {
      final raw = map.properties['connections'];
      if (raw is! List) continue;
      for (final c in raw) {
        final targetId = c['target'].toString().toLowerCase();
        expect(Maps.all.containsKey(targetId), isTrue,
            reason: '${map.id} → $targetId');
        final target = Maps.get(targetId);
        final direction = c['direction'] as String;
        final offset = (c['offset'] as num?)?.toInt() ?? 0;
        final horizontal = direction == 'north' || direction == 'south';
        final edgeY = direction == 'north'
            ? 0
            : direction == 'south'
                ? map.height - 1
                : 0;
        final edgeX = direction == 'west'
            ? 0
            : direction == 'east'
                ? map.width - 1
                : 0;
        final limit = horizontal ? map.width : map.height;
        var open = false;
        for (var i = 0; i < limit; i++) {
          final x = horizontal ? i : edgeX;
          final y = horizontal ? edgeY : i;
          if (map.isSolid(x, y)) continue;
          final entry = connectionEntry(
            target: target,
            direction: direction,
            offset: offset,
            x: x,
            y: y,
          );
          if (entry == null || target.isSolid(entry.x, entry.y)) continue;
          open = true;
          checked++;
          break;
        }
        if (!open) blockedByWaterOrLedge++;
      }
    }
    expect(checked, greaterThanOrEqualTo(70));
    expect(blockedByWaterOrLedge, 8,
        reason: 'conexões de água/correde precisam de surf/tratamento à parte');
  });

  test('barrancos existem só em OVERWORLD e são sólidos', () {
    const offsets = {
      'down': (0, 1),
      'up': (0, -1),
      'left': (-1, 0),
      'right': (1, 0),
    };
    var total = 0;
    var walkableLanding = 0;
    for (final map in Maps.all.values) {
      final raw = map.properties['ledges'];
      if (raw == null) continue;
      expect(map.properties['tileset'], 'OVERWORLD', reason: map.id);
      for (final entry in raw as List) {
        final x = (entry[0] as num).toInt();
        final y = (entry[1] as num).toInt();
        final dir = entry[2].toString();
        expect(offsets.containsKey(dir), isTrue, reason: '$dir em ${map.id}');
        expect(map.isSolid(x, y), isTrue, reason: '${map.id} ($x,$y)');
        final (dx, dy) = offsets[dir]!;
        total++;
        if (map.inBounds(x + dx, y + dy) && !map.isSolid(x + dx, y + dy)) {
          walkableLanding++;
        }
      }
    }
    expect(total, greaterThan(1500));
    expect(walkableLanding, greaterThan(1000));
  });

  test('árvores de CORTE só existem em OVERWORLD e são sólidas', () {
    var total = 0;
    final triggers = <String>{};
    for (final map in Maps.all.values) {
      final raw = map.properties['cutTrees'];
      if (raw == null) continue;
      expect(map.properties['tileset'], 'OVERWORLD', reason: map.id);
      for (final entry in raw as List) {
        expect(entry.length, 12, reason: map.id);
        final tx = (entry[0] as num).toInt();
        final ty = (entry[1] as num).toInt();
        final bx = (entry[2] as num).toInt();
        final by = (entry[3] as num).toInt();
        expect(map.inBounds(tx, ty), isTrue, reason: '${map.id} ($tx,$ty)');
        expect(map.inBounds(bx + 1, by + 1), isTrue, reason: map.id);
        expect(map.isSolid(tx, ty), isTrue, reason: '${map.id} ($tx,$ty)');

        final tree = map.cutTreeAt(tx, ty);
        expect(tree, isNotNull, reason: '${map.id} ($tx,$ty)');
        expect(tree!.ground.length, 4);
        expect(tree.collision.length, 4);
        final qi = (ty - by) * 2 + (tx - bx);
        expect(tree.collision[qi], 0,
            reason: 'a casa da árvore vira chão em ${map.id} ($tx,$ty)');
        expect(triggers.add('${map.id}:$tx,$ty'), isTrue, reason: map.id);
        total++;
      }
    }
    expect(total, greaterThanOrEqualTo(30));
  });

  test('spinners existem só nos três mapas do Red e o caminho é andável', () {
    const offsets = {
      'U': (0, -1),
      'D': (0, 1),
      'L': (-1, 0),
      'R': (1, 0),
    };
    final withSpinners = <String>{};
    var total = 0;
    for (final map in Maps.all.values) {
      final raw = map.properties['spinners'];
      if (raw == null) continue;
      withSpinners.add(map.id);
      for (final entry in raw as List) {
        expect(entry.length, 3, reason: map.id);
        final x = (entry[0] as num).toInt();
        final y = (entry[1] as num).toInt();
        final path = entry[2].toString();
        expect(path, isNotEmpty, reason: '${map.id} ($x,$y)');
        expect(map.inBounds(x, y), isTrue, reason: '${map.id} ($x,$y)');
        expect(map.isSolid(x, y), isFalse, reason: '${map.id} ($x,$y)');

        var cx = x, cy = y;
        for (final ch in path.split('')) {
          final delta = offsets[ch];
          expect(delta, isNotNull, reason: '$ch em ${map.id}');
          final (dx, dy) = delta!;
          cx += dx;
          cy += dy;
          expect(map.inBounds(cx, cy), isTrue,
              reason: '${map.id} ($x,$y) sai do mapa');
          expect(map.isSolid(cx, cy), isFalse,
              reason: '${map.id} ($x,$y) passa por sólido');
        }
        total++;
      }
    }
    expect(withSpinners, {
      'viridian_gym',
      'rocket_hideout_b2f',
      'rocket_hideout_b3f',
    });
    expect(total, greaterThan(60));
  });

  test('só a Caverna de Pedra é escura e as pedras de FORÇA existem', () {
    expect(Maps.get('rock_tunnel_1f').isDark, isTrue);
    expect(Maps.get('rock_tunnel_b1f').isDark, isTrue);
    expect(Maps.get('rock_tunnel_pokecenter').isDark, isFalse);
    expect(Maps.get('pallet_town').isDark, isFalse);
    expect(Maps.get('cerulean_cave_b1f').isDark, isFalse);

    final boulders = [
      for (final map in Maps.all.values)
        for (final npc in map.npcs)
          if (isBoulderNpc(npc)) (map, npc),
    ];
    expect(boulders, isNotEmpty);
    for (final (_, npc) in boulders) {
      expect(npc.sprite, 'villager', reason: 'a pedra usa a arte própria');
      expect(npc.role, NpcRole.talk);
    }
    final victory = Maps.get('victory_road_1f');
    final firstBoulder = victory.npcs.firstWhere(isBoulderNpc);
    final dest = boulderDestination(
      map: victory,
      x: firstBoulder.x,
      y: firstBoulder.y,
      dx: 1,
      dy: 0,
    );
    expect(dest, isNotNull);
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
    expect(staticEncounters, 13);
    expect(
      Maps.get('pokemon_mansion_3f')
          .npcs
          .any((n) => n.properties['staticSpecies'] == 'mew'),
      isFalse,
    );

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

  test('eventos ocultos do Red viram dados de mapa', () {
    var hiddenItems = 0;
    var trashCans = 0;
    var centerPcs = 0;
    var redPcs = 0;
    final flags = <String>{};
    for (final map in Maps.all.values) {
      final raw = map.properties['hiddenEvents'];
      if (raw is! List) continue;
      for (final entry in raw) {
        expect(entry, isA<List>());
        final x = (entry[0] as num).toInt();
        final y = (entry[1] as num).toInt();
        expect(map.inBounds(x, y), isTrue,
            reason: '${map.id} ($x,$y) fora do mapa');
        final function = entry[2].toString();
        if (function == 'HiddenItems') {
          hiddenItems++;
          final itemId = entry[3].toString();
          expect(data.items.containsKey(itemId), isTrue,
              reason: '${map.id} ($x,$y): $itemId');
          expect(flags.add(hiddenItemFlag(map.id, map.hiddenEventAt(x, y)!)),
              isTrue,
              reason: '${map.id} ($x,$y) repetido');
        } else if (function == 'GymTrashScript') {
          trashCans++;
        } else if (function == 'OpenPokemonCenterPC') {
          centerPcs++;
        } else if (function == 'OpenRedsPC') {
          redPcs++;
        }
      }
    }
    expect(hiddenItems, 52);
    expect(trashCans, 15);
    expect(centerPcs, 17);
    expect(redPcs, 1);

    final potion = Maps.get('viridian_forest').hiddenEventAt(1, 18);
    expect(potion?.function, 'HiddenItems');
    expect(potion?.arg, 'potion');
    expect(Maps.get('vermilion_gym').hiddenEventAt(1, 7)?.function,
        'GymTrashScript');
  });

  test('ginásios trazem cidade, líder e insígnia', () {
    const expected = {
      'pewter_gym': ('PEWTER CITY', 'BROCK', 0),
      'cerulean_gym': ('CERULEAN CITY', 'MISTY', 1),
      'vermilion_gym': ('VERMILION CITY', 'LT.SURGE', 2),
      'celadon_gym': ('CELADON CITY', 'ERIKA', 3),
      'fuchsia_gym': ('FUCHSIA CITY', 'KOGA', 4),
      'saffron_gym': ('SAFFRON CITY', 'SABRINA', 5),
      'cinnabar_gym': ('CINNABAR ISLAND', 'BLAINE', 6),
      'viridian_gym': ('VIRIDIAN CITY', 'GIOVANNI', 7),
    };
    for (final entry in expected.entries) {
      final raw = Maps.get(entry.key).properties['gym'];
      expect(raw, isA<Map>(), reason: entry.key);
      expect(raw['city'], entry.value.$1, reason: entry.key);
      expect(raw['leader'], entry.value.$2, reason: entry.key);
      expect(raw['badge'], entry.value.$3, reason: entry.key);
    }
    expect(Maps.get('fighting_dojo').properties['gym'], isNull);
  });

  test('porta do Ginásio de Vermilion guarda bloco fechado e aberto', () {
    final map = Maps.get('vermilion_gym');
    final door = map.door;
    expect(door, isNotNull);
    expect((door!.x, door.y), (4, 4));
    expect(door.closedGround.length, 4);
    expect(door.closedCollision.length, 4);
    expect(door.openGround.length, 4);
    expect(door.openCollision.length, 4);
    expect(door.closedGround, isNot(door.openGround));

    map.setDoor(closed: true);
    expect(map.ground[4 * map.width + 4], door.closedGround[0]);
    expect(map.collision[4 * map.width + 4], door.closedCollision[0]);

    map.setDoor(closed: false);
    expect(map.ground[4 * map.width + 4], door.openGround[0]);
    expect(map.collision[4 * map.width + 4], door.openCollision[0]);
    expect(map.isSolid(4, 4), isFalse);

    map.setDoor(closed: true);
  });

  test('interruptores da Mansão trocam blocos ao ligar e desligar', () {
    const switches = {
      'pokemon_mansion_1f': 4,
      'pokemon_mansion_2f': 3,
      'pokemon_mansion_3f': 2,
      'pokemon_mansion_b1f': 4,
    };
    for (final entry in switches.entries) {
      final map = Maps.get(entry.key);
      expect(map.switchDoors, hasLength(entry.value), reason: entry.key);
      for (final door in map.switchDoors) {
        expect(door.offGround, hasLength(4), reason: entry.key);
        expect(door.onGround, hasLength(4), reason: entry.key);
        expect(door.offGround, isNot(door.onGround), reason: entry.key);
        expect(door.offCollision.length, 4, reason: entry.key);
        expect(door.onCollision.length, 4, reason: entry.key);
      }
      expect(Maps.get('pallet_town').switchDoors, isEmpty);
    }

    final map = Maps.get('pokemon_mansion_1f');
    final door = map.switchDoors.first;
    map.applySwitchDoors(on: false);
    expect(map.ground[door.y * map.width + door.x], door.offGround[0]);
    map.applySwitchDoors(on: true);
    expect(map.ground[door.y * map.width + door.x], door.onGround[0]);
    expect(map.collision[door.y * map.width + door.x], door.onCollision[0]);
    map.applySwitchDoors(on: false);
  });

  test('portões do quiz de Cinnabar começam trancados', () {
    final map = Maps.get('cinnabar_gym');
    expect(map.gymGates, hasLength(6));
    expect(map.gymGates.map((g) => g.index), [1, 2, 3, 4, 5, 6]);
    expect(Maps.get('vermilion_gym').gymGates, isEmpty);

    map.applyGymGates(const <String>{});
    for (final gate in map.gymGates) {
      for (var i = 0; i < 4; i++) {
        final gx = gate.x + (i % 2), gy = gate.y + (i ~/ 2);
        expect(map.ground[gy * map.width + gx], gate.lockedGround[i]);
        expect(map.collision[gy * map.width + gx], gate.lockedCollision[i]);
      }
      expect(gate.lockedCollision, contains(1));
    }

    map.applyGymGates({
      for (final gate in map.gymGates) cinnabarGateFlag(gate.index),
    });
    for (final gate in map.gymGates) {
      for (var i = 0; i < 4; i++) {
        final gx = gate.x + (i % 2), gy = gate.y + (i ~/ 2);
        expect(map.ground[gy * map.width + gx], gate.openGround[i]);
        expect(map.collision[gy * map.width + gx], gate.openCollision[i]);
      }
      expect(map.isSolid(gate.x, gate.y), isFalse);
    }

    map.applyGymGates(const <String>{});
  });

  test('portas do Silph Co. abrem com a CARD KEY', () {
    const counts = {
      'silph_co_2f': 2,
      'silph_co_3f': 2,
      'silph_co_4f': 2,
      'silph_co_5f': 3,
      'silph_co_6f': 1,
      'silph_co_7f': 3,
      'silph_co_8f': 1,
      'silph_co_9f': 4,
      'silph_co_10f': 1,
      'silph_co_11f': 1,
    };
    var total = 0;
    for (final entry in counts.entries) {
      final map = Maps.get(entry.key);
      expect(map.cardKeyDoors, hasLength(entry.value), reason: entry.key);
      total += entry.value;
      for (final door in map.cardKeyDoors) {
        expect(door.closedGround, hasLength(4), reason: entry.key);
        expect(door.closedCollision, hasLength(4), reason: entry.key);
        expect(door.openGround, hasLength(4), reason: entry.key);
        expect(door.openCollision, hasLength(4), reason: entry.key);
        expect(door.closedGround, isNot(door.openGround), reason: entry.key);
        expect(door.closedCollision, contains(1), reason: entry.key);
        expect(door.openCollision, everyElement(0), reason: entry.key);
        expect(door.flag, startsWith('EVENT_SILPH_CO_'), reason: entry.key);
      }
    }
    expect(total, 20);
    expect(Maps.get('silph_co_1f').cardKeyDoors, isEmpty);
    expect(Maps.get('silph_co_elevator').cardKeyDoors, isEmpty);

    final map = Maps.get('silph_co_11f');
    final door = map.cardKeyDoors.single;
    expect((door.x, door.y), (6, 12));
    expect(door.flag, 'EVENT_SILPH_CO_11_UNLOCKED_DOOR');
    expect(map.cardKeyDoorAt(door.x + 1, door.y + 1)?.flag, door.flag);
    expect(map.cardKeyDoorAt(0, 0), isNull);

    map.applyCardKeyDoors(const <String>{});
    for (var i = 0; i < 4; i++) {
      final tx = door.x + (i % 2), ty = door.y + (i ~/ 2);
      expect(map.ground[ty * map.width + tx], door.closedGround[i]);
      expect(map.collision[ty * map.width + tx], door.closedCollision[i]);
    }
    expect(map.isSolid(door.x, door.y + 1), isTrue);

    map.applyCardKeyDoors({door.flag});
    for (var i = 0; i < 4; i++) {
      final tx = door.x + (i % 2), ty = door.y + (i ~/ 2);
      expect(map.ground[ty * map.width + tx], door.openGround[i]);
      expect(map.collision[ty * map.width + tx], 0);
    }
    expect(map.isSolid(door.x, door.y + 1), isFalse);
  });

  test('porta do Ginásio de Cinnabar exige a Chave Secreta', () {
    final map = Maps.get('cinnabar_island');
    final warp = map.warpAt(18, 3);
    expect(warp, isNotNull);
    expect(warp!.toMap, 'cinnabar_gym');
    expect(warp.requires, isNull);
    expect(warp.requiresItem, 'secret_key');
    expect(warp.blockedText, contains('trancada'));
    expect(Maps.get('cinnabar_gym').warpAt(16, 17)?.requiresItem, isNull);
  });

  test('itens de chão Gen 1 têm flag única e não podem ser pegos duas vezes',
      () {
    final flags = <String>{};
    var count = 0;
    for (final map in Maps.all.values) {
      for (final item in map.items) {
        count++;
        expect(item.flag, isNotNull, reason: '${map.id}/${item.itemId}');
        expect(flags.add(item.flag!), isTrue,
            reason: 'flag repetida: ${item.flag}');
      }
    }
    expect(count, greaterThan(100));
  });

  test('cache de render usa colunas do atlas', () {
    final pallet = Maps.get('pallet_town');
    final cache = MapRenderCache.build(pallet);
    expect(cache.source(0), const Rect.fromLTWH(0, 0, 16, 16));
    expect(cache.source(64), const Rect.fromLTWH(0, 16, 16, 16));
    expect(cache.source(65), const Rect.fromLTWH(16, 16, 16, 16));
  });
}
