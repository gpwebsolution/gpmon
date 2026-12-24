import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/options.dart';
import 'package:gpmon/ui/fx/fx_layer.dart';
import 'package:gpmon/ui/fx/palette.dart';
import 'package:gpmon/ui/title_screen.dart';

void main() {
  test('contraste alto adiciona um filtro de cor', () {
    final normal = PaletteService.apply(
      PaletteMode.sgb,
      const SizedBox(),
    );
    final high = PaletteService.apply(
      PaletteMode.sgb,
      const SizedBox(),
      highContrast: true,
    );
    expect(normal, isA<SizedBox>());
    expect(high, isA<ColorFiltered>());
    expect(PaletteService.highContrast(), isA<ColorFilter>());
  });

  testWidgets('título cabe com fonte grande', (tester) async {
    final c = GameController();
    addTearDown(c.dispose);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.12)),
        child: TitleScreen(ctrl: c),
      ),
    ));
    expect(tester.takeException(), isNull);
  });

  test('reduzir flashes remove inversões de tela', () {
    addTearDown(() => FxLayerController.reduceFlashes = false);
    final fx = FxLayerController();
    fx.invert(frames: 10);
    fx.setFrame(1);
    expect(fx.activeFilters, isNotEmpty);

    FxLayerController.reduceFlashes = true;
    expect(fx.activeFilters, isEmpty);
    fx.dispose();
  });

  test('reduzir flashes limita clarões a 18%', () {
    addTearDown(() => FxLayerController.reduceFlashes = false);
    FxLayerController.reduceFlashes = false;
    expect(FxLayerController.limitFlash(1), 1);
    expect(limitFlashAlpha(1, reduceFlashes: false), 1);
    expect(limitFlashAlpha(0.1, reduceFlashes: true), 0.1);

    FxLayerController.reduceFlashes = true;
    expect(FxLayerController.limitFlash(1), reducedFlashCap);
    expect(FxLayerController.limitFlash(0.5), reducedFlashCap);
    expect(limitFlashAlpha(1, reduceFlashes: true), reducedFlashCap);
  });
}
