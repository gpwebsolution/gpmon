import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/hud.dart';
import 'package:gpmon/ui/fx/palette_image.dart';
import 'package:gpmon/ui/title_screen.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await FxAtlas.load();
    await PixelFont.load();
    await rootBundle.load('assets/images/title_bg.png');
    await rootBundle.load('assets/images/logo.png');
  });

  tearDown(PaletteImageCache.clear);

  testWidgets('título Gen 1 destaca Pikachu com a paleta da espécie',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    final pikachu = Data.species['pikachu']!;
    await tester.runAsync(() async {
      await PaletteImageCache.imageFor(pikachu.frontAsset, pikachu.palette!);
    });
    await tester.pumpWidget(MaterialApp(home: TitleScreen(ctrl: ctrl)));
    await tester.runAsync(() async {
      await PaletteImageCache.imageFor(pikachu.frontAsset, pikachu.palette!);
    });
    await tester.pump();

    final featured = tester
        .widgetList<PaletteImage>(find.byType(PaletteImage))
        .where((w) => w.asset == pikachu.frontAsset)
        .toList();
    expect(featured, isNotEmpty, reason: 'Pikachu de destaque');
    expect(featured.first.palette, pikachu.palette);
  });

  testWidgets('espécie sem paleta não inventa destaque', (tester) async {
    final original = Data.species['pikachu']!;
    Data.species['pikachu'] = Species(
      id: original.id,
      name: original.name,
      types: original.types,
      hp: original.hp,
      atk: original.atk,
      def: original.def,
      spd: original.spd,
      special: original.special,
      xpYield: original.xpYield,
      captureRate: original.captureRate,
      growth: original.growth,
      rarity: original.rarity,
      learnset: original.learnset,
      evolutions: original.evolutions,
      tmhm: original.tmhm,
      dex: original.dex,
      height: original.height,
      weight: original.weight,
      category: original.category,
      description: original.description,
      palette: null,
      shinyPalette: null,
    );
    addTearDown(() => Data.species['pikachu'] = original);
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(home: TitleScreen(ctrl: ctrl)));
    await tester.pump();
    expect(
      find.byWidgetPredicate(
        (w) => w is PaletteImage && w.asset.endsWith('/025.png'),
      ),
      findsNothing,
    );
  });
}
