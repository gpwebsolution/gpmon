import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/hud.dart';
import 'package:gpmon/ui/fx/palette_image.dart';
import 'package:gpmon/ui/fx/phase5_palettes.dart';
import 'package:gpmon/ui/gb.dart';
import 'package:gpmon/ui/pause_overlay.dart';
import 'package:gpmon/ui/title_screen.dart';
import 'package:gpmon/ui/fx/red_font.dart';

const _goldenKey = Key('golden');

Future<void> _loadUiFonts() async {
  final loader = FontLoader('PixelifySans')
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Bold.ttf'));
  await loader.load();
}

Future<void> _setSurface(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(Gb.screenW, Gb.screenH);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _capture(Widget child) => RepaintBoundary(
      key: _goldenKey,
      child: SizedBox(
        width: Gb.screenW,
        height: Gb.screenH,
        child: child,
      ),
    );

Future<void> _precache(WidgetTester tester, Iterable<String> assets) async {
  await tester.runAsync(() async {
    final context = tester.element(find.byKey(_goldenKey));
    for (final asset in assets) {
      await precacheImage(AssetImage(asset), context);
    }
  });
  await tester.pump();
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
    await FxAtlas.load();
    await RedFont.load();
    await _loadUiFonts();
  });
  setUp(PaletteImageCache.clear);

  testWidgets('golden: HUD de batalha', (tester) async {
    await _setSurface(tester);
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: _capture(Container(
        color: Gb.bg,
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HudBox(
              child: SizedBox(
                width: 128,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    RedText('FOLHINHA'),
                    RedText('Nv4   HP 22/35', scale: 0.8),
                    SizedBox(height: 2),
                    HudBar(fraction: 0.62, width: 120, height: 8),
                    SizedBox(height: 2),
                    HudBar(fraction: 0.3, width: 120, height: 4, exp: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            HudBox(
              child: SizedBox(
                width: 128,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    RedText('BRASITO   Nv8'),
                    SizedBox(height: 2),
                    HudBar(fraction: 0.15, width: 120, height: 8),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Row(children: [
              HudStatusIcon(Status.poison),
              SizedBox(width: 4),
              HudStatusIcon(Status.paralysis),
              SizedBox(width: 4),
              HudStatusIcon(Status.sleep),
              Spacer(),
              HudCursor(size: 8),
            ]),
          ],
        ),
      )),
    ));
    await tester.pump();
    await expectLater(
      find.byKey(_goldenKey),
      matchesGoldenFile('goldens/hud.png'),
    );
  });

  testWidgets('golden: tela de título', (tester) async {
    await _setSurface(tester);
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    final pikachu = Data.species.values.firstWhere((sp) => sp.dex == 25);
    await tester.runAsync(() async {
      await PaletteImageCache.imageFor(pikachu.frontAsset, pikachu.palette!);
      await PaletteImageCache.imageFor(
          'assets/images/ui/title_player.png', Phase5Palettes.mew);
    });
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: _capture(TitleScreen(ctrl: ctrl)),
    ));
    await _precache(tester, const [
      'assets/images/title_bg.png',
      'assets/images/logo.png',
    ]);
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(_goldenKey),
      matchesGoldenFile('goldens/title_screen.png'),
    );
  });

  testWidgets('golden: tela de criaturas do menu de pausa', (tester) async {
    await _setSurface(tester);
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    final rng = Random(7);
    ctrl.state.team.add(Creature.create('bulbasaur', 8, rng: rng));
    ctrl.state.team.add(Creature.create('caterpie', 4, rng: rng));

    await tester.runAsync(() async {
      for (final cr in ctrl.state.team) {
        await PaletteImageCache.imageFor(
            cr.species.iconAsset, cr.species.palette!);
      }
    });
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: _capture(Container(
        color: const Color(0xFF88A868),
        child: PauseOverlay(ctrl: ctrl),
      )),
    ));
    ctrl.input.down(Btn.a);
    await tester.pump();

    await _precache(tester, [
      for (final cr in ctrl.state.team) cr.species.iconAsset,
    ]);
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(_goldenKey),
      matchesGoldenFile('goldens/party.png'),
    );
    ctrl.input.reset();
  });
}
