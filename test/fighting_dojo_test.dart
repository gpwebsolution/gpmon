import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/world_game.dart';

NpcDef _ball(MapDef map, String textId) => map.npcs.singleWhere(
      (n) => n.properties['textId'] == textId,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
  });

  test('Dojô de Luta esconde apenas a Poké Bola do Hitmon escolhido', () {
    final map = Maps.get('fighting_dojo');
    final lee = _ball(map, 'TEXT_FIGHTINGDOJO_HITMONLEE_POKE_BALL');
    final chan = _ball(map, 'TEXT_FIGHTINGDOJO_HITMONCHAN_POKE_BALL');

    expect(npcHiddenByStory(lee, const {}), isFalse);
    expect(npcHiddenByStory(chan, const {}), isFalse);

    const leeChosen = {'event_got_hitmon', 'event_got_hitmonlee'};
    expect(npcHiddenByStory(lee, leeChosen), isTrue);
    expect(npcHiddenByStory(chan, leeChosen), isFalse);

    const chanChosen = {'event_got_hitmon', 'event_got_hitmonchan'};
    expect(npcHiddenByStory(lee, chanChosen), isFalse);
    expect(npcHiddenByStory(chan, chanChosen), isTrue);

    const legacySave = {'event_got_hitmon'};
    expect(npcHiddenByStory(lee, legacySave), isTrue);
    expect(npcHiddenByStory(chan, legacySave), isTrue);
  });
}
