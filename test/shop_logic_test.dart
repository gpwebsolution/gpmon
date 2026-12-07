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

  test('dinheiro tem teto de ¥999.999 e piso zero', () {
    final s = GameState.newGame()..money = GameState.maxMoney - 10;
    s.addMoney(100);
    expect(s.money, GameState.maxMoney);
    s.addMoney(-GameState.maxMoney * 2);
    expect(s.money, 0);
  });

  test('save com dinheiro acima do teto é limitado ao carregar', () {
    final raw = GameState.newGame().toJson()..['money'] = 2000000;
    expect(GameState.fromJson(raw).money, GameState.maxMoney);
  });

  test('sortimento da Vila cresce com a primeira insígnia', () {
    final s = GameState.newGame();
    final shop = ShopLogic(shop: Data.shops['village']!, state: s);
    bool has(String id) => shop.availableEntries.any((e) => e.item == id);

    expect(has('ball_great'), isFalse);
    expect(shop.buy('ball_great', 1).ok, isFalse);

    s.setBadge(0);
    expect(has('ball_great'), isTrue);
    expect(shop.buy('ball_great', 1).ok, isTrue);
    expect(s.itemCount('ball_great'), 1);
  });

  test('Porto libera itens finais com duas insígnias', () {
    final s = GameState.newGame();
    final shop = ShopLogic(shop: Data.shops['porto']!, state: s);
    bool has(String id) => shop.availableEntries.any((e) => e.item == id);

    for (final id in ['maxpotion', 'fullrestore', 'maxrevive', 'water_stone']) {
      expect(has(id), isFalse, reason: id);
    }

    s.setBadge(0);
    expect(has('ball_ultra'), isTrue);
    expect(has('maxpotion'), isFalse);

    s.setBadge(1);
    for (final id in ['maxpotion', 'fullrestore', 'maxrevive', 'water_stone']) {
      expect(has(id), isTrue, reason: id);
    }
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
