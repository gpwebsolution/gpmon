import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';

NpcDef _npc(String mapId, String textId) => Maps.get(mapId).npcs.singleWhere(
      (n) => n.properties['textId'] == textId,
    );

GameController _controller() {
  final c = GameController();
  addTearDown(c.dispose);
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.loadGen1();
    await Maps.loadGen1();
  });

  test('portões da Ciclovia e Rota 22 têm guardas com textId do Red', () {
    expect(_npc('route_16_gate_1f', 'TEXT_ROUTE16GATE1F_GUARD').x, 4);
    expect(_npc('route_18_gate_1f', 'TEXT_ROUTE18GATE1F_GUARD').x, 4);
    expect(_npc('route_22_gate', 'TEXT_ROUTE22GATE_GUARD').x, 6);
  });

  test('guarda da Rota 16 exige bicicleta na mochila para explicar a Ciclovia',
      () {
    final c = _controller();
    final guard = _npc('route_16_gate_1f', 'TEXT_ROUTE16GATE1F_GUARD');

    c.interactNpc(guard);
    expect(c.dialog!.pages.join('\n'), contains('pedestres'));

    c.state.addItem('bicycle', 1);
    c.interactNpc(guard);
    expect(c.dialog!.pages.join('\n'), contains('passeio'));
  });

  test('guarda da Rota 22 exige a Insígnia Rocha', () {
    final c = _controller();
    final guard = _npc('route_22_gate', 'TEXT_ROUTE22GATE_GUARD');

    c.interactNpc(guard);
    expect(c.dialog!.pages.join('\n'), contains('ROCHA'));
    expect(c.dialog!.pages.join('\n'), contains('regras'));

    c.state.setBadge(0);
    c.interactNpc(guard);
    expect(c.dialog!.pages.join('\n'), contains('Pode passar'));
  });

  test('Rota 23 tem 7 faixas e cada guarda/nadador exige sua insígnia', () {
    const textIds = {
      1: 'TEXT_ROUTE23_GUARD5',
      2: 'TEXT_ROUTE23_GUARD4',
      3: 'TEXT_ROUTE23_GUARD3',
      4: 'TEXT_ROUTE23_SWIMMER2',
      5: 'TEXT_ROUTE23_SWIMMER1',
      6: 'TEXT_ROUTE23_GUARD2',
      7: 'TEXT_ROUTE23_GUARD1',
    };
    expect(route23BadgeRows.length, 7);
    for (final entry in textIds.entries) {
      final npc = _npc('route_23', entry.value);
      final c = _controller();
      c.interactNpc(npc);
      expect(c.dialog!.pages.join('\n'), contains('ainda não tem'));
      c.state.setBadge(entry.key);
      c.interactNpc(npc);
      expect(c.dialog!.pages.join('\n'), contains('Ah! Essa é a'));
      expect(c.state.flags, contains(route23PassedBadgeFlags[entry.key]!));
    }
  });
}
