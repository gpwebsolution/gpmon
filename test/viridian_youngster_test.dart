import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';

NpcDef _npc() => Maps.get('viridian_city').npcs.singleWhere(
      (n) => n.properties['textId'] == 'TEXT_VIRIDIANCITY_YOUNGSTER2',
    );

GameController _controller() {
  final c = GameController();
  addTearDown(c.dispose);
  c.state.mapId = 'viridian_city';
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
  });

  test('pergunta com SIM/NÃO e explica CATERPIE e WEEDLE no SIM', () {
    final c = _controller();

    c.interactNpc(_npc());
    expect(c.dialog!.pages.join('\n'), contains('lagartas'));
    expect(c.dialog!.choices, ['SIM', 'NÃO']);

    c.closeDialog(0);
    final text = c.dialog!.pages.join('\n');
    expect(text, contains('CATERPIE'));
    expect(text, contains('WEEDLE'));
    expect(text, contains('FERROADA VENENOSA'));
    c.closeDialog(0);
    expect(c.dialog, isNull);
  });

  test('NÃO responde “Ah, tudo bem então!”', () {
    final c = _controller();

    c.interactNpc(_npc());
    c.closeDialog(1);

    expect(c.dialog!.pages.join('\n'), contains('tudo bem'));
    c.closeDialog(0);
    expect(c.dialog, isNull);
  });
}
