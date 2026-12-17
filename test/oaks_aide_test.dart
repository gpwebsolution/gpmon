import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';

const _route2 = 'TEXT_ROUTE2GATE_OAKS_AIDE';
const _route11 = 'TEXT_ROUTE11GATE2F_OAKS_AIDE';
const _route15 = 'TEXT_ROUTE15GATE2F_OAKS_AIDE';

NpcDef _aide(String mapId, String textId) => Maps.get(mapId).npcs.singleWhere(
      (n) => n.properties['textId'] == textId,
    );

GameController _controller() {
  final c = GameController();
  addTearDown(c.dispose);
  return c;
}

void _ownKinds(GameController c, int count) {
  for (final id in Data.species.keys.take(count)) {
    c.state.registerOwned(id);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.loadGen1();
    await Maps.loadGen1();
  });

  test('os 3 ajudantes do Carvalho têm textId próprio e sprite de cientista',
      () {
    final aides = {
      'route_2_gate': _route2,
      'route_11_gate_2f': _route11,
      'route_15_gate_2f': _route15,
    };
    for (final entry in aides.entries) {
      final npc = _aide(entry.key, entry.value);
      expect(npc.properties['originalSprite'], 'SPRITE_SCIENTIST');
    }
    expect(Data.items['hm05'], isNotNull);
    expect(Data.items['itemfinder'], isNotNull);
    expect(Data.items['exp_all'], isNotNull);
  });

  test('Rota 2 oferece HM05 com SIM/NÃO e recusa com menos de 10 espécies', () {
    final c = _controller();

    c.interactNpc(_aide('route_2_gate', _route2));
    expect(c.dialog!.choices, ['SIM', 'NÃO']);
    expect(c.dialog!.pages.join('\n'), contains('10'));
    expect(c.dialog!.pages.join('\n'), contains('HM05'));

    c.closeDialog(0);
    expect(c.dialog!.pages.join('\n'), contains('só tem'));
    expect(c.state.itemCount('hm05'), 0);
    expect(c.state.flags, isNot(contains('event_got_hm05')));
  });

  test('recusar o ajudante não entrega o item nem marca a flag', () {
    final c = _controller();
    _ownKinds(c, 10);

    c.interactNpc(_aide('route_2_gate', _route2));
    c.closeDialog(1);

    expect(c.dialog!.pages.join('\n'), contains('Ah, entendi'));
    expect(c.state.itemCount('hm05'), 0);
    expect(c.state.flags, isNot(contains('event_got_hm05')));
  });

  test('com 10 espécies o ajudante da Rota 2 entrega HM05 uma vez', () {
    final c = _controller();
    _ownKinds(c, 10);

    c.interactNpc(_aide('route_2_gate', _route2));
    c.closeDialog(0);

    expect(c.state.itemCount('hm05'), 1);
    expect(c.state.flags, contains('event_got_hm05'));
    expect(c.dialog!.pages.join('\n'), contains('HM05'));

    c.interactNpc(_aide('route_2_gate', _route2));
    expect(c.dialog!.choices, isEmpty);
    expect(c.dialog!.pages.join('\n'), contains('CLARÃO'));
    expect(c.state.itemCount('hm05'), 1);
  });

  test('Rota 11 exige 30 espécies e entrega o LOCALIZADOR', () {
    final c = _controller();
    _ownKinds(c, 29);

    c.interactNpc(_aide('route_11_gate_2f', _route11));
    c.closeDialog(0);
    expect(c.state.itemCount('itemfinder'), 0);
    expect(c.dialog!.pages.join('\n'), contains('29'));

    c.state.registerOwned(Data.species.keys.elementAt(29));
    c.interactNpc(_aide('route_11_gate_2f', _route11));
    c.closeDialog(0);
    expect(c.state.itemCount('itemfinder'), 1);
    expect(c.state.flags, contains('event_got_itemfinder'));
  });

  test('Rota 15 exige 50 espécies e entrega PARTILHA EXP.', () {
    final c = _controller();
    _ownKinds(c, 50);

    c.interactNpc(_aide('route_15_gate_2f', _route15));
    expect(c.dialog!.pages.join('\n'), contains('50'));
    c.closeDialog(0);

    expect(c.state.itemCount('exp_all'), 1);
    expect(c.state.flags, contains('event_got_exp_all'));
  });
}
