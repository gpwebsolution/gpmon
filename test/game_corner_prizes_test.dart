import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';

const _vendor1 = 'TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_1';
const _vendor2 = 'TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_2';
const _vendor3 = 'TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_3';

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

  test('prizes.json traz as 3 bancas do Red ligadas às placas do Cassino', () {
    expect(Data.prizes, hasLength(3));
    expect(Data.prizes.keys.toSet(), {'mon1', 'mon2', 'tms'});
    expect(Data.prizeVendorForTextId('TEXT_NAO_EXISTE'), isNull);

    final map = Maps.get('game_corner_prize_room');
    expect(map.signTextIds.values.toSet(),
        containsAll({_vendor1, _vendor2, _vendor3}));

    final v1 = Data.prizeVendorForTextId(_vendor1)!;
    expect(
      v1.prizes.map((p) => '${p.species}:${p.level}:${p.price}').toList(),
      ['abra:9:180', 'clefairy:8:500', 'nidorina:17:1200'],
    );
    final v2 = Data.prizeVendorForTextId(_vendor2)!;
    expect(
      v2.prizes.map((p) => '${p.species}:${p.level}:${p.price}').toList(),
      ['dratini:18:2800', 'scyther:25:5500', 'porygon:26:9999'],
    );
    final v3 = Data.prizeVendorForTextId(_vendor3)!;
    expect(
      v3.prizes.map((p) => '${p.item}:${p.price}').toList(),
      ['tm23:3300', 'tm15:5500', 'tm50:7700'],
    );
  });

  test('sem COIN CASE não abre a troca', () {
    final c = _controller();
    c.state.coins = 9999;

    c.openPrizeVendor(Data.prizeVendorForTextId(_vendor1)!);

    expect(c.dialog!.pages.single, contains('COIN CASE'));
    expect(c.dialog!.choices, isEmpty);
    expect(c.state.coins, 9999);
    expect(c.state.team, isEmpty);
  });

  test('NÃO, OBRIGADO cancela sem gastar moedas', () {
    final c = _controller()
      ..state.addItem('coin_case', 1)
      ..state.coins = 500;

    c.openPrizeVendor(Data.prizeVendorForTextId(_vendor1)!);
    expect(c.dialog!.choices,
        ['ABRA  180', 'CLEFAIRY  500', 'NIDORINA  1200', 'NÃO, OBRIGADO']);

    c.closeDialog(3);
    expect(c.dialog, isNull);
    expect(c.state.coins, 500);
    expect(c.state.team, isEmpty);
  });

  test('moedas insuficientes recusam o prêmio', () {
    final c = _controller()
      ..state.addItem('coin_case', 1)
      ..state.coins = 179;

    c.openPrizeVendor(Data.prizeVendorForTextId(_vendor1)!);
    c.closeDialog(0);
    c.closeDialog(0);

    expect(c.dialog!.pages.single, contains('mais moedas'));
    expect(c.state.coins, 179);
    expect(c.state.team, isEmpty);
  });

  test('compra Abra por 180 moedas no nível 9 do Red', () {
    final c = _controller()
      ..state.addItem('coin_case', 1)
      ..state.coins = 500;

    c.openPrizeVendor(Data.prizeVendorForTextId(_vendor1)!);
    c.closeDialog(0);
    expect(c.dialog!.choices, ['SIM', 'NÃO']);
    c.closeDialog(0);

    expect(c.state.coins, 320);
    expect(c.state.team.single.speciesId, 'abra');
    expect(c.state.team.single.level, 9);
    expect(c.state.dexOwned, contains('abra'));
    expect(c.dialog!.pages.single, contains('ABRA'));
  });

  test('compra Porygon por 9999 moedas no nível 26', () {
    final c = _controller()
      ..state.addItem('coin_case', 1)
      ..state.coins = 9999;

    c.openPrizeVendor(Data.prizeVendorForTextId(_vendor2)!);
    c.closeDialog(2);
    c.closeDialog(0);

    expect(c.state.coins, 0);
    expect(c.state.team.single.speciesId, 'porygon');
    expect(c.state.team.single.level, 26);
  });

  test('compra TM23 Dragon Rage por 3300 moedas', () {
    final c = _controller()
      ..state.addItem('coin_case', 1)
      ..state.coins = 4000;

    c.openPrizeVendor(Data.prizeVendorForTextId(_vendor3)!);
    c.closeDialog(0);
    c.closeDialog(0);

    expect(c.state.coins, 700);
    expect(c.state.itemCount('tm23'), 1);
    expect(c.state.team, isEmpty);
    expect(c.dialog!.pages.single, contains('TM23'));
  });

  test('sem espaço na equipe/caixas não cobra as moedas', () {
    final c = _controller()
      ..state.addItem('coin_case', 1)
      ..state.coins = 180;
    for (var i = 0; i < 6; i++) {
      c.state.team.add(Creature.create('pidgey', 5));
    }
    for (final box in c.state.boxes) {
      while (box.length < GameState.boxSize) {
        box.add(Creature.create('pidgey', 5));
      }
    }

    c.openPrizeVendor(Data.prizeVendorForTextId(_vendor1)!);
    c.closeDialog(0);
    c.closeDialog(0);

    expect(c.dialog!.pages.single, contains('espaço'));
    expect(c.state.coins, 180);
    expect(c.state.team, hasLength(6));
  });

  test('cancelar a confirmação mostra "Ah, tudo bem." sem cobrar', () {
    final c = _controller()
      ..state.addItem('coin_case', 1)
      ..state.coins = 500;

    c.openPrizeVendor(Data.prizeVendorForTextId(_vendor1)!);
    c.closeDialog(0);
    c.closeDialog(1);

    expect(c.dialog!.pages.single, 'Ah, tudo bem.');
    expect(c.state.coins, 500);
    expect(c.state.team, isEmpty);
  });
}
