import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/script/scripts.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
    await Scripts.load();
  });

  test('itens escondidos ficam em tiles acessíveis e usam ids válidos', () {
    const expected = {
      'home': (2, 2, 'potion'),
      'village': (17, 13, 'potion'),
      'route1': (16, 4, 'ball'),
      'route2': (6, 10, 'superpotion'),
      'route3': (10, 12, 'ball'),
      'sea_route': (14, 7, 'superpotion'),
      'cave1': (12, 7, 'leaf_stone'),
      'cave1_deep': (2, 10, 'item_tm03'),
    };
    final flags = <String>{};
    for (final entry in expected.entries) {
      final map = Maps.get(entry.key);
      final (x, y, itemId) = entry.value;
      final item = map.itemAt(x, y);
      expect(item, isNotNull, reason: '${entry.key} ($x,$y)');
      expect(item!.itemId, itemId, reason: entry.key);
      expect(Data.items.containsKey(item.itemId), isTrue, reason: item.itemId);
      expect(item.flag, isNotNull, reason: entry.key);
      expect(flags.add(item.flag!), isTrue,
          reason: 'flag repetida: ${item.flag}');
      expect(map.isSolid(x, y), isFalse, reason: '${entry.key} ($x,$y)');
    }
  });

  test('todos os itens de mapa são válidos e têm flag única', () {
    final flags = <String>{};
    for (final map in Maps.all.values) {
      for (final item in map.items) {
        expect(Data.items.containsKey(item.itemId), isTrue,
            reason: '${map.id}: ${item.itemId}');
        expect(item.count, greaterThan(0), reason: map.id);
        expect(item.flag, isNotNull, reason: '${map.id} ${item.itemId}');
        expect(flags.add(item.flag!), isTrue,
            reason: 'flag repetida: ${item.flag}');
      }
    }
  });

  test('novos NPCs têm scripts carregados nos mapas', () {
    for (final (mapId, npcId, script) in [
      ('town3', 'menino', 'npc_menino'),
      ('store', 'cliente', 'npc_cliente_porto'),
      ('sea_route', 'marujo', 'npc_marujo'),
      ('cave1', 'minerador', 'npc_minerador'),
    ]) {
      final npc = Maps.get(mapId).npcs.where((n) => n.id == npcId);
      expect(npc, isNotEmpty, reason: '$mapId/$npcId');
      expect(npc.first.script, script, reason: '$mapId/$npcId');
      expect(Scripts.engine.get(script), isNotNull, reason: script);
    }
  });

  test('placa do fundo da caverna aponta para o script', () {
    final deep = Maps.get('cave1_deep');
    expect(deep.tileAt(8, 3), 9);
    expect(deep.signScripts['8,3'], 'sign_deep');
    expect(Scripts.engine.get('sign_deep'), isNotNull);
  });
}
