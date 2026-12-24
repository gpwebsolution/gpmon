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

  test('Super Nerd 1 pergunta sobre o Museu com SIM/NÃO', () {
    final c = _controller();
    final npc = _npc('pewter_city', 'TEXT_PEWTERCITY_SUPER_NERD1');

    c.interactNpc(npc);
    expect(c.dialog!.pages.join('\n'), contains('MUSEU'));
    expect(c.dialog!.choices, hasLength(2));

    c.closeDialog(0);
    expect(c.dialog!.pages.join('\n'), contains('MONTANHA DA LUA'));
    c.closeDialog(0);

    c.interactNpc(npc);
    c.closeDialog(1);
    expect(c.dialog!.pages.join('\n'), contains('Sério'));
    expect(c.dialog!.pages.join('\n'), contains('logo ali'));
  });

  test('Super Nerd 2 alterna REPEL e trabalho duro', () {
    final c = _controller();
    final npc = _npc('pewter_city', 'TEXT_PEWTERCITY_SUPER_NERD2');

    c.interactNpc(npc);
    expect(c.dialog!.pages.join('\n'), contains('Sabe o que eu'));
    c.closeDialog(0);
    expect(c.dialog!.pages.join('\n'), contains('trabalho duro'));
    c.closeDialog(0);

    c.interactNpc(npc);
    c.closeDialog(1);
    expect(c.dialog!.pages.join('\n'), contains('REPEL'));
    expect(c.dialog!.pages.join('\n'), contains('jardim'));
  });

  test('Jovem de Pewter chama para o Ginásio antes de Brock', () {
    final c = _controller();
    final npc = _npc('pewter_city', 'TEXT_PEWTERCITY_YOUNGSTER');

    c.interactNpc(npc);
    expect(c.dialog!.pages.join('\n'), contains('Me siga'));
    expect(c.dialog!.pages.join('\n'), contains('BROCK'));
    c.closeDialog(0);

    c.state.setBadge(0);
    c.interactNpc(npc);
    expect(c.dialog!.pages.join('\n'), contains('enfrentar o BROCK'));
    expect(c.dialog!.pages.join('\n'), isNot(contains('Me siga')));
  });

  test('Guia do Ginásio de Pewter dá a dica e muda de fala após a insígnia',
      () {
    final c = _controller();
    final npc = _npc('pewter_gym', 'TEXT_PEWTERGYM_GYM_GUIDE');

    c.interactNpc(npc);
    expect(c.dialog!.pages.join('\n'), contains('mestre POKéMON'));
    expect(c.dialog!.choices, hasLength(2));
    c.closeDialog(0);
    expect(c.dialog!.pages.join('\n'), contains('Certo'));
    expect(c.dialog!.pages.join('\n'), contains('LISTA POKéMON'));
    c.closeDialog(0);

    c.interactNpc(npc);
    c.closeDialog(1);
    expect(c.dialog!.pages.join('\n'), contains('grátis'));
    expect(c.dialog!.pages.join('\n'), contains('LISTA POKéMON'));
    c.closeDialog(0);

    c.state.setBadge(0);
    c.interactNpc(npc);
    expect(c.dialog!.pages.join('\n'), contains('campeão POKéMON'));
  });
}
