import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';

GameController _controller() {
  final c = GameController();
  addTearDown(c.dispose);
  return c;
}

NpcDef _npc(String mapId, String textId) => Maps.get(mapId).npcs.singleWhere(
      (n) => n.properties['textId'] == textId,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
  });

  test('marinheiro do S.S. Anne confere o bilhete pelo lado do portão', () {
    final c = _controller();
    final sailor = _npc('vermilion_city', 'TEXT_VERMILIONCITY_SAILOR1');

    c.interactNpc(sailor, playerX: 19, playerY: 29);
    expect(c.dialog!.pages.join('\n'), contains('bilhete'));
    expect(c.dialog!.pages.join('\n'), contains('precisa'));
    c.closeDialog(0);

    c.state.addItem('s_s_ticket', 1);
    c.interactNpc(sailor, playerX: 19, playerY: 31);
    expect(c.dialog!.pages.join('\n'), contains('BILHETE S.S.'));
    expect(c.dialog!.pages.join('\n'), contains('Ótimo'));
    expect(c.dialog!.pages.join('\n'), isNot(contains('precisa')));
  });

  test('marinheiro cumprimenta quem fala pelo lado e após a partida', () {
    final c = _controller();
    final sailor = _npc('vermilion_city', 'TEXT_VERMILIONCITY_SAILOR1');

    c.interactNpc(sailor, playerX: 18, playerY: 30);
    expect(c.dialog!.pages.join('\n'), contains('Bem-vindo'));
    expect(c.dialog!.pages.join('\n'), isNot(contains('bilhete')));

    c.state.flags.add('event_ss_anne_left');
    c.interactNpc(sailor, playerX: 19, playerY: 29);
    expect(c.dialog!.pages.join('\n'), contains('partiu'));
    expect(c.dialog!.pages.join('\n'), isNot(contains('bilhete')));
  });

  test('gambler de Vermilion anuncia a partida do S.S. Anne', () {
    final c = _controller();
    final gambler = _npc('vermilion_city', 'TEXT_VERMILIONCITY_GAMBLER1');

    c.interactNpc(gambler);
    expect(c.dialog!.pages.join('\n'), contains('ancorado'));

    c.state.flags.add('event_ss_anne_left');
    c.interactNpc(gambler);
    expect(c.dialog!.pages.join('\n'), contains('partiu'));
    expect(c.dialog!.pages.join('\n'), contains('ano'));
    expect(c.dialog!.pages.join('\n'), isNot(contains('ancorado')));
  });
}
