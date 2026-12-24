import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/ui/dex_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/palette.dart';
import 'package:gpmon/ui/fx/palette_image.dart';
import 'package:gpmon/ui/fx/red_font.dart';
import 'package:gpmon/ui/gb.dart';
import 'package:gpmon/ui/options_panel.dart';
import 'package:gpmon/ui/test_panel_overlay.dart';

const _goldenKey = Key('phase1-font-golden');
const _emulatorSize = Size(1080, 2340);

class _ToleranceComparator extends LocalFileComparator {
  _ToleranceComparator(super.testFile);

  static const double _tolerance = 0.002;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    if (autoUpdateGoldenFiles) {
      await update(golden, imageBytes);
      return true;
    }
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    final passed = result.passed || result.diffPercent <= _tolerance;
    if (passed) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}

Future<void> _loadUiFonts() async {
  final loader = FontLoader('PixelifySans')
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Bold.ttf'));
  await loader.load();
}

void _installComparator() {
  final previous = goldenFileComparator;
  goldenFileComparator = _ToleranceComparator(
    Uri.parse('test/red_font_goldens_test.dart'),
  );
  addTearDown(() => goldenFileComparator = previous);
}

Widget _framed(PaletteMode mode, Widget child) => RepaintBoundary(
      key: _goldenKey,
      child: PaletteService.apply(
        mode,
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            backgroundColor: const Color(0xFF071120),
            body: Center(
              child: AspectRatio(
                aspectRatio: 160 / 144,
                child: ClipRect(
                  child: ColoredBox(color: Colors.black, child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );

Future<void> _setEmulatorSurface(WidgetTester tester) async {
  tester.view
    ..physicalSize = _emulatorSize
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _warmSpeciesPalette(
    WidgetTester tester, Iterable<String> ids) async {
  await tester.runAsync(() async {
    for (final id in ids) {
      final sp = Data.species[id];
      if (sp == null || sp.palette == null) continue;
      await PaletteImageCache.imageFor(sp.iconAsset, sp.palette!);
      await PaletteImageCache.imageFor(sp.iconAsset, GbTones.list);
      await PaletteImageCache.imageFor(sp.frontAsset, sp.palette!);
      await PaletteImageCache.imageFor(sp.frontAsset, GbTones.list);
    }
  });
}

Future<void> _precacheSpecies(
  WidgetTester tester,
  Iterable<String> ids,
  BuildContext context,
) async {
  await tester.runAsync(() async {
    for (final id in ids) {
      final sp = Data.species[id];
      if (sp == null) continue;
      await precacheImage(AssetImage(sp.iconAsset), context);
    }
  });
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await FxAtlas.load();
    RedFont.reset();
    await RedFont.load();
    await _loadUiFonts();
  });

  tearDown(PaletteImageCache.clear);

  for (final (tag, mode) in [
    ('cor', PaletteMode.sgb),
    ('verde', PaletteMode.gb),
  ]) {
    testWidgets('golden fase 1: GPDex em $tag', (tester) async {
      _installComparator();
      await _setEmulatorSurface(tester);
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      final ids = ['bulbasaur', 'ivysaur', 'venusaur', 'charmander', 'pidgey'];
      ctrl.state.dexSeen.addAll(ids);
      ctrl.state.dexCaught.addAll(['ivysaur', 'charmander']);
      await _warmSpeciesPalette(tester, ids);
      await tester.pumpWidget(_framed(mode, DexOverlay(ctrl: ctrl)));
      await tester.pump();
      final context = tester.element(find.byType(DexOverlay));
      await _precacheSpecies(tester, ids, context);
      await tester.pump();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(_goldenKey),
        matchesGoldenFile('goldens/phase1/dex_$tag.png'),
      );
    });

    testWidgets('golden fase 1: opções em $tag', (tester) async {
      _installComparator();
      await _setEmulatorSurface(tester);
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      await tester.pumpWidget(_framed(
        mode,
        GbScaled(
          child: ColoredBox(
            color: Colors.black,
            child: OptionsPanel(ctrl: ctrl, onClose: () {}),
          ),
        ),
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(_goldenKey),
        matchesGoldenFile('goldens/phase1/options_$tag.png'),
      );
    });

    testWidgets('golden fase 1: modo teste em $tag', (tester) async {
      _installComparator();
      await _setEmulatorSurface(tester);
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      await tester.pumpWidget(_framed(mode, TestPanelOverlay(ctrl: ctrl)));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(_goldenKey),
        matchesGoldenFile('goldens/phase1/test_panel_$tag.png'),
      );
    });
  }
}
