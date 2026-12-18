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
    await Data.loadGen1();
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

  testWidgets('título antigo sem paletas não inventa destaque', (tester) async {
    await tester.runAsync(() => Data.load());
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
