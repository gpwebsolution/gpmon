import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';

GameController _controller() {
  final c = GameController();
  addTearDown(c.dispose);
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
  });

  NpcDef scientist() => Maps.get('museum_1f').npcs.singleWhere(
        (n) => n.properties['textId'] == 'TEXT_MUSEUM1F_SCIENTIST1',
      );

  test('cientista atrás do balcão explica o ÂMBAR com SIM/NÃO', () {
    final c = _controller();
    final npc = scientist();

    c.interactNpc(npc, playerX: 13, playerY: 4);
    expect(c.dialog!.pages.join('\n'), contains('ÂMBAR'));
    expect(c.dialog!.choices, hasLength(2));

    c.closeDialog(0);
    expect(c.dialog!.pages.join('\n'), contains('laboratório'));
    c.closeDialog(0);

    c.interactNpc(npc, playerX: 12, playerY: 3);
    c.closeDialog(1);
    expect(c.dialog!.pages.join('\n'), contains('seiva'));
  });

  test('ingresso do Museu custa ¥50 e marca a flag da visita', () {
    final c = _controller();
    c.state.money = 100;

    c.interactNpc(scientist(), playerX: 11, playerY: 4);
    expect(c.dialog!.pages.join('\n'), contains('¥50'));
    c.closeDialog(0);

    expect(c.state.money, 50);
    expect(c.state.flags, contains('event_bought_museum_ticket'));
    expect(c.dialog!.pages.join('\n'), contains('Obrigado'));

    c.closeDialog(0);
    c.interactNpc(scientist(), playerX: 11, playerY: 4);
    expect(c.dialog!.pages.join('\n'), contains('explorar'));
  });

  test('recusa ou dinheiro insuficiente não marca a flag nem cobra', () {
    final c = _controller();
    c.state.money = 100;

    c.interactNpc(scientist(), playerX: 11, playerY: 4);
    c.closeDialog(1);
    expect(c.dialog!.pages.join('\n'), contains('Volte sempre'));
    expect(c.state.flags, isNot(contains('event_bought_museum_ticket')));
    expect(c.state.money, 100);
    c.closeDialog(0);

    c.state.money = 10;
    c.interactNpc(scientist(), playerX: 11, playerY: 4);
    c.closeDialog(0);
    expect(c.dialog!.pages.join('\n'), contains('dinheiro'));
    expect(c.state.flags, isNot(contains('event_bought_museum_ticket')));
    expect(c.state.money, 10);
  });

  test('posição diferente pede para ir ao outro lado', () {
    final c = _controller();
    c.interactNpc(scientist(), playerX: 11, playerY: 5);
    expect(c.dialog!.pages.join('\n'), contains('outro lado'));
  });

  test('entrar em Pewter City reseta a flag do ingresso', () {
    final c = _controller()..onMapEntered('museum_1f');
    c.state.flags.add('event_bought_museum_ticket');
    c.onMapEntered('pewter_city');
    expect(c.state.flags, isNot(contains('event_bought_museum_ticket')));
  });
}
