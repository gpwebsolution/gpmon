import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/dex_logic.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/dex_overlay.dart';
import 'package:gpmon/ui/fx/creature_sprite.dart';
import 'package:gpmon/ui/gb.dart';
import 'package:gpmon/ui/town_map_view.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    final loader = FontLoader('PixelifySans')
      ..addFont(rootBundle.load('assets/fonts/PixelifySans-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/PixelifySans-Bold.ttf'));
    await loader.load();
  });

  test('GPDex usa a ordem e o número da Pokédex nacional', () {
    final entries = buildDex(GameState.newGame());
    expect(entries.length, 151);
    expect(entries.first.species.id, 'bulbasaur');
    expect(entries.first.number, 1);
    expect(entries.last.species.id, 'mew');
    expect(entries.last.number, 151);
    for (final entry in entries) {
      expect(entry.number, entry.species.dex);
    }
    final numbers = [for (final e in entries) e.number];
    expect(numbers, [...numbers]..sort());
  });

  testWidgets('lista mostra ícone 16×16 das espécies vistas/capturadas',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    final state = ctrl.state;
    final ids = Data.species.keys.take(4).toList();
    state.dexSeen.addAll(ids);
    state.dexCaught.add(ids.first);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: DexOverlay(ctrl: ctrl)));
    await tester.pump();
    expect(tester.takeException(), isNull);
    final images = tester
        .widgetList<PixelImage>(find.byType(PixelImage))
        .map((w) => w.asset)
        .toList();
    for (final id in ids) {
      expect(images, contains(Data.species[id]!.iconAsset));
    }
    expect(find.text('?'), findsWidgets);
  });

  testWidgets('ficha abre sem cortar a descrição', (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    final ids = Data.species.keys.take(4).toList();
    ctrl.state.dexSeen.addAll([...ids, 'pidgey']);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: DexOverlay(ctrl: ctrl)));
    await tester.pump();
    ctrl.input.down(Btn.a);
    await tester.pump(const Duration(milliseconds: 20));
    expect(tester.takeException(), isNull);
    expect(find.byType(CreatureSprite), findsOneWidget);
    expect(tester.widgetList<FittedBox>(find.byType(FittedBox)), isNotEmpty);
    final badges =
        tester.widgetList<TypeBadge>(find.byType(TypeBadge)).toList();
    final first = Data.species[ids.first]!;
    expect(badges.map((b) => b.type), containsAll(first.types),
        reason: 'ficha mostra cores dos tipos');
  });

  testWidgets('ficha mantém descrição e botão ÁREA original', (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    final ids = Data.species.keys.take(4).toList();
    ctrl.state.dexSeen.addAll(ids);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: DexOverlay(ctrl: ctrl)));
    await tester.pump();
    expect(find.text('RARAS'), findsNothing);
    expect(find.text('TODAS'), findsNothing);

    for (var i = 0; i < 15; i++) {
      ctrl.input.down(Btn.down);
    }
    ctrl.input.down(Btn.a);
    await tester.pump(const Duration(milliseconds: 20));
    expect(tester.takeException(), isNull);
    expect(find.text('ÁREA'), findsOneWidget);
    expect(find.text('ONDE ENCONTRAR'), findsNothing);
    expect(find.text('LEND.'), findsNothing);
    expect(find.textContaining('Categoria:'), findsOneWidget);

    ctrl.input.down(Btn.right);
    await tester.pump();
    expect(find.byType(TownMapView), findsOneWidget);
    ctrl.input.down(Btn.right);
    await tester.pump();
    expect(find.textContaining('Categoria:'), findsOneWidget);
    ctrl.input.down(Btn.b);
    await tester.pump();
    ctrl.input.reset();
  });
}
