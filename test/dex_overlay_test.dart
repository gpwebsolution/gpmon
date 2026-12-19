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
    await tester.pumpWidget(MaterialApp(home: DexOverlay(ctrl: ctrl)));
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
    ctrl.state.dexSeen.addAll(ids);
    await tester.pumpWidget(MaterialApp(home: DexOverlay(ctrl: ctrl)));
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

  testWidgets('GPDex filtra raras e mostra selo RARA/LEND.', (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(home: DexOverlay(ctrl: ctrl)));
    await tester.pump();
    ctrl.input.down(Btn.right);
    await tester.pump();
    expect(find.text('RARAS'), findsOneWidget);
    expect(find.text('RARA'), findsWidgets);
    ctrl.input.down(Btn.right);
    await tester.pump();
    expect(find.text('TODAS'), findsOneWidget);

    for (var i = 0; i < 143; i++) {
      ctrl.input.down(Btn.down);
    }
    ctrl.input.down(Btn.a);
    await tester.pump(const Duration(milliseconds: 20));
    expect(tester.takeException(), isNull);
    expect(find.text('ONDE ENCONTRAR'), findsOneWidget);
    expect(find.text('LEND.'), findsOneWidget);
    expect(find.textContaining('Ilhas Seafoam B4F'), findsWidgets);
    ctrl.input.down(Btn.right);
    await tester.pump();
    expect(find.text('DADOS'), findsOneWidget);
    expect(tester.takeException(), isNull);
    ctrl.input.down(Btn.b);
    await tester.pump();
    ctrl.input.reset();
  });

  testWidgets('GPDex mostra fontes de pesca sem estourar a ficha',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(home: DexOverlay(ctrl: ctrl)));
    await tester.pump();
    for (var i = 0; i < 128; i++) {
      ctrl.input.down(Btn.down);
    }
    ctrl.input.down(Btn.a);
    await tester.pump(const Duration(milliseconds: 20));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('PESCA'), findsWidgets);
    expect(find.textContaining('PRESENTE'), findsWidgets);
    ctrl.input.reset();
  });
}
