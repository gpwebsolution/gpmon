import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';

NpcDef _npc(String textId) => Maps.get('game_corner').npcs.singleWhere(
      (n) => n.properties['textId'] == textId,
    );

GameController _controller({
  bool withCase = true,
  int money = 3000,
  int coins = 0,
}) {
  final c = GameController();
  addTearDown(c.dispose);
  c.state
    ..mapId = 'game_corner'
    ..money = money
    ..coins = coins;
  if (withCase) c.state.addItem('coin_case', 1);
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
  });

  test('Caixa do Cassino troca ¥1000 por 50 fichas repetidamente', () {
    final c = _controller();

    c.interactNpc(_npc('TEXT_GAMECORNER_CLERK1'));
    expect(c.dialog!.pages.join('\n'), contains('CASINO ROCKET'));
    expect(c.dialog!.choices, ['SIM', 'NÃO']);
    c.closeDialog(0);

    expect(c.state.money, 2000);
    expect(c.state.coins, 50);
    expect(c.dialog!.pages.join('\n'), contains('50\nfichas'));
    c.closeDialog(0);

    c.interactNpc(_npc('TEXT_GAMECORNER_CLERK1'));
    c.closeDialog(0);
    expect(c.state.money, 1000);
    expect(c.state.coins, 100);
  });

  test('recusar fichas não cobra dinheiro', () {
    final c = _controller();

    c.interactNpc(_npc('TEXT_GAMECORNER_CLERK1'));
    c.closeDialog(1);

    expect(c.state.money, 3000);
    expect(c.state.coins, 0);
    expect(c.dialog!.pages.join('\n'), contains('Não?'));
  });

  test('Caixa exige PORTA-FICHAS, espaço e dinheiro antes de vender', () {
    final noCase = _controller(withCase: false);
    noCase.interactNpc(_npc('TEXT_GAMECORNER_CLERK1'));
    noCase.closeDialog(0);
    expect(noCase.dialog!.pages.join('\n'), contains('PORTA-FICHAS'));
    expect(noCase.state.money, 3000);
    expect(noCase.state.coins, 0);

    final broke = _controller(money: 999);
    broke.interactNpc(_npc('TEXT_GAMECORNER_CLERK1'));
    broke.closeDialog(0);
    expect(broke.dialog!.pages.join('\n'), contains('dinheiro'));
    expect(broke.state.money, 999);
    expect(broke.state.coins, 0);

    final full = _controller(coins: 9990);
    full.interactNpc(_npc('TEXT_GAMECORNER_CLERK1'));
    full.closeDialog(0);
    expect(full.dialog!.pages.join('\n'), contains('cheia'));
    expect(full.state.money, 3000);
    expect(full.state.coins, 9990);
  });

  test('Pescador dá 10 fichas uma vez e exige PORTA-FICHAS', () {
    final c = _controller();
    final npc = _npc('TEXT_GAMECORNER_FISHING_GURU');

    c.interactNpc(npc);
    expect(c.dialog!.pages.join('\n'), contains('jogar'));
    expect(c.state.coins, 0);
    c.closeDialog(0);

    expect(c.state.coins, 10);
    expect(c.state.flags, contains('event_got_10_coins'));
    c.closeDialog(0);

    c.interactNpc(npc);
    expect(c.dialog!.pages.join('\n'), contains('sorte'));
    expect(c.state.coins, 10);
    c.closeDialog(0);

    final noCase = _controller(withCase: false);
    noCase.interactNpc(npc);
    noCase.closeDialog(0);
    expect(noCase.dialog!.pages.join('\n'), contains('PORTA-FICHAS'));
    expect(noCase.state.coins, 0);
    expect(noCase.state.flags, isNot(contains('event_got_10_coins')));
  });

  test('Caixeiro 2 dá 20 fichas uma vez e respeita o limite', () {
    final c = _controller();
    final npc = _npc('TEXT_GAMECORNER_CLERK2');

    c.interactNpc(npc);
    expect(c.dialog!.pages.join('\n'), contains('fichas'));
    c.closeDialog(0);
    expect(c.state.coins, 20);
    expect(c.state.flags, contains('event_got_20_coins_2'));
    c.closeDialog(0);

    c.interactNpc(npc);
    expect(c.dialog!.pages.join('\n'), contains('Droga'));
    expect(c.state.coins, 20);
    c.closeDialog(0);

    final full = _controller(coins: 9990);
    full.interactNpc(npc);
    full.closeDialog(0);
    expect(full.dialog!.pages.join('\n'), contains('muitas'));
    expect(full.state.coins, 9990);
    expect(full.state.flags, isNot(contains('event_got_20_coins_2')));
  });

  test('Cavalheiro dá 20 fichas uma vez e recusa quando cheio', () {
    final c = _controller();
    final npc = _npc('TEXT_GAMECORNER_GENTLEMAN');

    c.interactNpc(npc);
    expect(c.dialog!.pages.join('\n'), contains('xô'));
    c.closeDialog(0);
    expect(c.state.coins, 20);
    expect(c.state.flags, contains('event_got_20_coins'));
    c.closeDialog(0);

    c.interactNpc(npc);
    expect(c.dialog!.pages.join('\n'), contains('truque'));
    expect(c.state.coins, 20);
    c.closeDialog(0);

    final full = _controller(coins: 9990);
    full.interactNpc(npc);
    full.closeDialog(0);
    expect(full.dialog!.pages.join('\n'), contains('próprias'));
    expect(full.state.coins, 9990);
    expect(full.state.flags, isNot(contains('event_got_20_coins')));
  });

  test('Guia do Cassino muda a fala após derrotar Erika', () {
    final c = _controller();
    final npc = _npc('TEXT_GAMECORNER_GYM_GUIDE');

    c.interactNpc(npc);
    expect(c.dialog!.pages.join('\n'), contains('ERIKA'));
    expect(c.dialog!.pages.join('\n'), contains('planta'));
    c.closeDialog(0);

    c.state.setBadge(3);
    c.interactNpc(npc);
    expect(c.dialog!.pages.join('\n'), contains('ERIKA'));
    c.closeDialog(0);

    c.state.setBadge(4);
    c.interactNpc(npc);
    expect(c.dialog!.pages.join('\n'), contains('oferecem'));
    expect(c.dialog!.pages.join('\n'), contains('fichas'));
    c.closeDialog(0);
  });
}
