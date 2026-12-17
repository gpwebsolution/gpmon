import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';

NpcDef _girl() => Maps.get('celadon_mart_roof').npcs.singleWhere(
      (n) => n.properties['textId'] == 'TEXT_CELADONMARTROOF_LITTLE_GIRL',
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.loadGen1();
    await Maps.loadGen1();
  });

  test('mapa do terraço tem 3 máquinas e a menina com textId próprio', () {
    final map = Maps.get('celadon_mart_roof');
    expect(
      map.signTextIds.values.toSet(),
      containsAll({
        'TEXT_CELADONMARTROOF_VENDING_MACHINE1',
        'TEXT_CELADONMARTROOF_VENDING_MACHINE2',
        'TEXT_CELADONMARTROOF_VENDING_MACHINE3',
      }),
    );
    expect(_girl().properties['originalSprite'], 'SPRITE_LITTLE_GIRL');
  });

  test('máquina lista as 3 bebidas com os preços do Red e cancela', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.money = 1000;

    c.openVendingMachine();
    expect(c.dialog!.choices, [
      'FRESH WATER  ¥200',
      'SODA POP  ¥300',
      'LEMONADE  ¥350',
      'CANCELAR',
    ]);

    c.closeDialog(3);
    expect(c.dialog!.pages.single, contains('sede'));
    expect(c.state.money, 1000);
    expect(c.state.itemCount('fresh_water'), 0);
    expect(c.state.itemCount('soda_pop'), 0);
    expect(c.state.itemCount('lemonade'), 0);
  });

  test('compra Fresh Water por ¥200', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.money = 1000;

    c.openVendingMachine();
    c.closeDialog(0);

    expect(c.state.money, 800);
    expect(c.state.itemCount('fresh_water'), 1);
    expect(c.dialog!.pages.single, contains('FRESH WATER'));
  });

  test('compra Soda Pop por ¥300 e Lemonade por ¥350', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.money = 1000;

    c.openVendingMachine();
    c.closeDialog(1);
    expect(c.state.money, 700);
    expect(c.state.itemCount('soda_pop'), 1);

    c.openVendingMachine();
    c.closeDialog(2);
    expect(c.state.money, 350);
    expect(c.state.itemCount('lemonade'), 1);
  });

  test('dinheiro insuficiente não cobra nem entrega bebida', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.money = 250;

    c.openVendingMachine();
    c.closeDialog(2);

    expect(c.dialog!.pages.single, contains('dinheiro'));
    expect(c.state.money, 250);
    expect(c.state.itemCount('lemonade'), 0);
  });

  test('menina sem bebidas diz que está com sede', () {
    final c = GameController();
    addTearDown(c.dispose);

    c.interactNpc(_girl());

    expect(c.dialog!.pages.single, contains('sede'));
    expect(c.dialog!.choices, isEmpty);
  });

  test('menina troca Fresh Water por TM13 uma vez', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.addItem('fresh_water', 2);

    c.interactNpc(_girl());
    expect(c.dialog!.choices, ['SIM', 'NÃO']);
    c.closeDialog(0);
    expect(c.dialog!.choices, ['FRESH WATER']);
    c.closeDialog(0);

    expect(c.state.itemCount('fresh_water'), 1);
    expect(c.state.itemCount('tm13'), 1);
    expect(c.state.flags, contains('event_got_tm13'));
    expect(c.dialog!.pages.last, contains('TM13'));

    c.interactNpc(_girl());
    c.closeDialog(0);
    c.closeDialog(0);
    expect(c.dialog!.pages.single, contains('sede'));
    expect(c.state.itemCount('fresh_water'), 1);
    expect(c.state.itemCount('tm13'), 1);
  });

  test('menina oferece só as bebidas que o jogador tem, em ordem do Red', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.addItem('lemonade', 1);
    c.state.addItem('soda_pop', 1);

    c.interactNpc(_girl());
    c.closeDialog(0);

    expect(c.dialog!.choices, ['SODA POP', 'LEMONADE']);
  });

  test('Soda Pop dá TM48 e Lemonade dá TM49', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.addItem('soda_pop', 1);
    c.state.addItem('lemonade', 1);

    c.interactNpc(_girl());
    c.closeDialog(0);
    c.closeDialog(0);
    expect(c.state.itemCount('tm48'), 1);
    expect(c.state.flags, contains('event_got_tm48'));

    c.interactNpc(_girl());
    c.closeDialog(0);
    c.closeDialog(0);
    expect(c.state.itemCount('tm49'), 1);
    expect(c.state.flags, contains('event_got_tm49'));
  });

  test('recusar a oferta da menina não gasta bebida', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.addItem('fresh_water', 1);

    c.interactNpc(_girl());
    c.closeDialog(1);

    expect(c.state.itemCount('fresh_water'), 1);
    expect(c.state.flags, isNot(contains('event_got_tm13')));
  });
}
