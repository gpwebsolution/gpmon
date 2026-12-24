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
      ShopLogic(shop: Data.shops['pewter_mart_clerk']!, state: state);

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
    final s = GameState.newGame()..items['s_s_ticket'] = 1;
    final r = logic(s).sell('s_s_ticket', 1);
    expect(r.ok, isFalse);
    expect(s.itemCount('s_s_ticket'), 1);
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

  test('as 16 lojas do Red vendem itens e preços existentes', () {
    expect(Data.shops, hasLength(16));
    for (final shop in Data.shops.values) {
      final s = GameState.newGame()..money = 999999;
      final l = ShopLogic(shop: shop, state: s);
      expect(shop.entries, isNotEmpty, reason: shop.id);
      for (final entry in shop.entries) {
        final item = Data.items[entry.item];
        expect(item, isNotNull, reason: '${shop.id}: ${entry.item}');
        expect(entry.price, item!.price, reason: '${shop.id}: ${entry.item}');
        expect(l.buy(entry.item, 1).ok, isTrue,
            reason: '${shop.id}: ${entry.item}');
      }
    }
  });

  test('loja de TMs de Celadon usa os preços de tm_prices.asm', () {
    final shop = Data.shops['celadon_mart2_f_clerk2']!;
    final doubleTeam = shop.entries.firstWhere((e) => e.item == 'tm32');
    expect(Data.items['tm32']!.price, 1000);
    expect(doubleTeam.price, 1000);
    final megaPunch = shop.entries.firstWhere((e) => e.item == 'tm01');
    expect(megaPunch.price, 3000);
  });

  testWidgets('widget da loja monta e mostra o menu', (tester) async {
    final ctrl = GameController();
    final shop = Data.shops['viridian_mart_clerk']!;
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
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
