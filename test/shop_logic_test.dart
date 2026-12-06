import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/shop_logic.dart';
import 'package:gpmon/ui/shop_overlay.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  ShopLogic logic(GameState state) =>
      ShopLogic(shop: Data.shops['village']!, state: state);

  test('compra desconta dinheiro e adiciona item', () {
    final s = GameState.newGame()..money = 1000;
    final r = logic(s).buy('potion', 2);
    expect(r.ok, isTrue);
    expect(r.message, contains('Obrigado'));
    expect(s.money, 400);
    expect(s.itemCount('potion'), 5);
  });

  test('compra falha sem dinheiro suficiente', () {
    final s = GameState.newGame()..money = 100;
    final r = logic(s).buy('potion', 1);
    expect(r.ok, isFalse);
    expect(r.message, contains('dinheiro'));
    expect(s.money, 100);
    expect(s.itemCount('potion'), 3);
  });

  test('limite de 99 unidades por item', () {
    final s = GameState.newGame()
      ..money = 99999
      ..items['potion'] = 98;
    final r = logic(s).buy('potion', 2);
    expect(r.ok, isFalse);
    expect(r.message, contains('99'));
    expect(s.itemCount('potion'), 98);
  });

  test('venda paga metade do preço', () {
    final s = GameState.newGame()..money = 0;
    final r = logic(s).sell('potion', 2);
    expect(r.ok, isTrue);
    expect(s.money, 300);
    expect(s.itemCount('potion'), 1);
  });

  test('item-chave não pode ser vendido', () {
    final s = GameState.newGame()..items['chave_vila'] = 1;
    final r = logic(s).sell('chave_vila', 1);
    expect(r.ok, isFalse);
    expect(s.itemCount('chave_vila'), 1);
  });

  testWidgets('widget da loja monta e mostra o menu', (tester) async {
    final ctrl = GameController();
    final shop = Data.shops['village']!;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ShopOverlay(ctrl: ctrl, shop: shop),
      ),
    ));
    await tester.pump();
    expect(find.text('COMPRAR'), findsOneWidget);
    expect(find.text('VENDER'), findsOneWidget);
    expect(find.text('SAIR'), findsOneWidget);
  });
}
