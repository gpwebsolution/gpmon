import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/script/scripts.dart';
import 'package:gpmon/game/world_game.dart';

GameController _controller() {
  final c = GameController();
  addTearDown(c.dispose);
  return c;
}

NpcDef _npc(String mapId, String textId) => Maps.get(mapId).npcs.singleWhere(
      (n) => n.properties['textId'] == textId,
    );

Future<void> _settle() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await Scripts.load();
  });

  test('Sr. Fuji resgatado liga as flags do evento', () async {
    final c = _controller();
    c.state.mapId = 'pokemon_tower_7f';
    final fuji = _npc('pokemon_tower_7f', 'TEXT_POKEMONTOWER7F_MR_FUJI');

    c.interactNpc(fuji);
    expect(c.dialog!.pages.join('\n'), contains('Venha comigo'));
    expect(c.state.flags, isNot(contains('event_rescued_mr_fuji')));

    c.closeDialog(0);
    await _settle();
    expect(c.state.flags, contains('event_rescued_mr_fuji'));
    expect(c.state.flags, contains('event_rescued_mr_fuji_2'));
  });

  test('Fuji some da torre e aparece na casa depois do resgate', () {
    final tower = _npc('pokemon_tower_7f', 'TEXT_POKEMONTOWER7F_MR_FUJI');
    final house = _npc('mr_fujis_house', 'TEXT_MRFUJISHOUSE_MR_FUJI');

    expect(npcHiddenByStory(tower, const {}), isFalse);
    expect(npcHiddenByStory(house, const {}), isTrue);

    final rescued = {'event_rescued_mr_fuji'};
    expect(npcHiddenByStory(tower, rescued), isTrue);
    expect(npcHiddenByStory(house, rescued), isFalse);
  });

  test('moradores de Lavender mudam de fala após o resgate', () {
    final c = _controller();

    c.interactNpc(_npc('mr_fujis_house', 'TEXT_MRFUJISHOUSE_SUPER_NERD'));
    expect(c.dialog!.pages.join('\n'), contains('não está'));
    c.closeDialog(0);

    c.interactNpc(_npc('mr_fujis_house', 'TEXT_MRFUJISHOUSE_LITTLE_GIRL'));
    expect(c.dialog!.pages.join('\n'), contains('bondoso'));
    c.closeDialog(0);

    c.interactNpc(_npc(
        'lavender_cubone_house', 'TEXT_LAVENDERCUBONEHOUSE_BRUNETTE_GIRL'));
    expect(c.dialog!.pages.join('\n'), contains('ROCKET'));
    c.closeDialog(0);

    c.interactNpc(_npc('lavender_mart', 'TEXT_LAVENDERMART_COOLTRAINER_M'));
    expect(c.dialog!.pages.join('\n'), contains('REVIVER'));
    c.closeDialog(0);

    c.state.flags.add('event_rescued_mr_fuji');

    c.interactNpc(_npc('mr_fujis_house', 'TEXT_MRFUJISHOUSE_SUPER_NERD'));
    expect(c.dialog!.pages.join('\n'), contains('orando'));
    c.closeDialog(0);

    c.interactNpc(_npc('mr_fujis_house', 'TEXT_MRFUJISHOUSE_LITTLE_GIRL'));
    expect(c.dialog!.pages.join('\n'), contains('quentinho'));
    c.closeDialog(0);

    c.interactNpc(_npc(
        'lavender_cubone_house', 'TEXT_LAVENDERCUBONEHOUSE_BRUNETTE_GIRL'));
    expect(c.dialog!.pages.join('\n'), contains('FANTASMA'));
    c.closeDialog(0);

    c.interactNpc(_npc('lavender_mart', 'TEXT_LAVENDERMART_COOLTRAINER_M'));
    expect(c.dialog!.pages.join('\n'), contains('PEPITA'));
    expect(c.dialog!.pages.join('\n'), contains('5000'));
    c.closeDialog(0);
  });

  test('menina de Lavender pergunta sobre fantasmas com SIM/NÃO', () {
    final c = _controller();
    final girl = _npc('lavender_town', 'TEXT_LAVENDERTOWN_LITTLE_GIRL');

    c.interactNpc(girl);
    expect(c.dialog!.pages.join('\n'), contains('FANTASMAS'));
    expect(c.dialog!.choices, hasLength(2));

    c.closeDialog(0);
    expect(c.dialog!.pages.join('\n'), contains('Sério'));
    c.closeDialog(0);

    c.interactNpc(girl);
    c.closeDialog(1);
    expect(c.dialog!.pages.join('\n'), contains('Hahaha'));
    expect(c.dialog!.pages.join('\n'), contains('mão branca'));
    c.closeDialog(0);
  });

  test('Sr. Fuji entrega a Poké Flauta ao ser visitado em casa', () async {
    final c = _controller();
    c.state.flags.add('event_rescued_mr_fuji');
    final fuji = _npc('mr_fujis_house', 'TEXT_MRFUJISHOUSE_MR_FUJI');

    c.interactNpc(fuji);
    expect(c.dialog!.pages.join('\n'), contains('missão'));
    c.closeDialog(0);
    await _settle();

    expect(c.state.itemCount('poke_flute'), 1);
    expect(c.dialog!.pages.join('\n'), contains('Poké Flauta'));
    c.closeDialog(0);
    await _settle();
    expect(c.state.flags, contains('event_got_poke_flute'));
  });
}
