import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';

const _guardTextIds = [
  'TEXT_ROUTE5GATE_GUARD',
  'TEXT_ROUTE6GATE_GUARD',
  'TEXT_ROUTE7GATE_GUARD',
  'TEXT_ROUTE8GATE_GUARD',
];

NpcDef _guard(String mapId, String textId) => Maps.get(mapId).npcs.singleWhere(
      (n) => n.properties['textId'] == textId,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.loadGen1();
    await Maps.loadGen1();
  });

  test('os 4 portões de Saffron têm guarda com textId próprio', () {
    final maps = {
      'route_5_gate': 'TEXT_ROUTE5GATE_GUARD',
      'route_6_gate': 'TEXT_ROUTE6GATE_GUARD',
      'route_7_gate': 'TEXT_ROUTE7GATE_GUARD',
      'route_8_gate': 'TEXT_ROUTE8GATE_GUARD',
    };
    for (final entry in maps.entries) {
      final npc = _guard(entry.key, entry.value);
      expect(npc.properties['originalSprite'], 'SPRITE_GUARD');
    }
  });

  test('sem bebida o guarda explica a sede e mantém a passagem fechada', () {
    final c = GameController();
    addTearDown(c.dispose);

    c.interactNpc(_guard('route_5_gate', _guardTextIds[0]));

    expect(c.dialog!.pages.join('\n'), contains('sede'));
    expect(c.dialog!.pages.join('\n'), contains('bloqueada'));
    expect(c.saffronGuardDrinkGiven, isFalse);
  });

  test('bebida é consumida e libera os guardas globalmente', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.addItem('lemonade', 1);
    c.state.addItem('soda_pop', 1);
    c.state.addItem('fresh_water', 1);

    c.interactNpc(_guard('route_6_gate', _guardTextIds[1]));

    expect(c.state.itemCount('fresh_water'), 0);
    expect(c.state.itemCount('soda_pop'), 1);
    expect(c.state.itemCount('lemonade'), 1);
    expect(c.saffronGuardDrinkGiven, isTrue);
    expect(c.dialog!.pages.join('\n'), contains('SAFFRON CITY'));
  });

  test('prioridade da lista do Red: Soda Pop antes de Lemonade', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.addItem('lemonade', 1);
    c.state.addItem('soda_pop', 1);

    c.interactNpc(_guard('route_7_gate', _guardTextIds[2]));

    expect(c.state.itemCount('soda_pop'), 0);
    expect(c.state.itemCount('lemonade'), 1);
    expect(c.saffronGuardDrinkGiven, isTrue);
  });

  test('depois de liberado o guarda agradece e não consome mais bebidas', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.flags.add(GameController.saffronGuardFlag);
    c.state.addItem('fresh_water', 1);

    c.interactNpc(_guard('route_8_gate', _guardTextIds[3]));

    expect(c.dialog!.pages.single, contains('Obrigado'));
    expect(c.state.itemCount('fresh_water'), 1);
  });
}
