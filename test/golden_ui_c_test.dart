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
import 'package:gpmon/ui/fx/palette.dart';
import 'package:gpmon/ui/fx/creature_sprite.dart';
import 'package:gpmon/ui/fx/palette_image.dart';
import 'package:gpmon/ui/fx/phase5_palettes.dart';
import 'package:gpmon/ui/gb.dart';
import 'package:gpmon/ui/pause_overlay.dart';
import 'package:gpmon/ui/title_screen.dart';
import 'package:gpmon/ui/fx/red_font.dart';

const _goldenKey = Key('golden-ui-c');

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

Widget _capture(PaletteMode mode, Widget child) => RepaintBoundary(
      key: _goldenKey,
      child: SizedBox(
        width: Gb.screenW,
        height: Gb.screenH,
        child: PaletteService.apply(mode, child),
      ),
    );

Future<void> _waitPaletteImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  });
  await tester.pump();
}

Future<void> _precacheImages(
  WidgetTester tester,
  Iterable<String> assets,
) async {
  final context = tester.element(find.byKey(_goldenKey));
  await tester.runAsync(() async {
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

  tearDown(PaletteImageCache.clear);

  for (final mode in [PaletteMode.sgb, PaletteMode.gb]) {
    final tag = mode == PaletteMode.sgb ? 'cor' : 'verde';

    testWidgets('golden C: HUD em $tag', (tester) async {
      await _setSurface(tester);
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: _capture(
          mode,
          Container(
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
                        RedText('PIKACHU'),
                        RedText('Nv12  HP 22/35', scale: 0.8),
                        SizedBox(height: 2),
                        HudBar(fraction: 0.62, width: 120, height: 8),
                        SizedBox(height: 2),
                        Row(children: [
                          TypeBadge(ElementType.electric, fontSize: 5),
                          SizedBox(width: 3),
                          TypeBadge(ElementType.normal, fontSize: 5),
                        ]),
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
                        RedText('CHARMANDER  Nv8'),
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
                  HudStatusIcon(Status.burn),
                  SizedBox(width: 4),
                  HudStatusIcon(Status.paralysis),
                  SizedBox(width: 4),
                  HudStatusIcon(Status.sleep),
                  SizedBox(width: 4),
                  HudStatusIcon(Status.freeze),
                  Spacer(),
                  HudCursor(size: 8),
                ]),
              ],
            ),
          ),
        ),
      ));
      await tester.pump();
      await expectLater(
        find.byKey(_goldenKey),
        matchesGoldenFile('goldens/ui_c_hud_$tag.png'),
      );
    });

    testWidgets('golden C: título em $tag', (tester) async {
      await _setSurface(tester);
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      final sp = Data.species['pikachu']!;
      await tester.runAsync(() async {
        await PaletteImageCache.imageFor(sp.frontAsset, sp.palette!);
        await PaletteImageCache.imageFor(sp.frontAsset, GbTones.list);
        await PaletteImageCache.imageFor(
            'assets/images/ui/title_player.png', Phase5Palettes.mew);
        await PaletteImageCache.imageFor(
            'assets/images/ui/title_player.png', GbTones.list);
        await PaletteImageCache.imageFor(
            'assets/images/title_bg.png', GbTones.list);
        await PaletteImageCache.imageFor(
            'assets/images/logo.png', GbTones.list);
      });
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: _capture(mode, TitleScreen(ctrl: ctrl)),
      ));
      await _precacheImages(tester, [
        'assets/images/title_bg.png',
        'assets/images/logo.png',
      ]);
      await _waitPaletteImages(tester);
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(_goldenKey),
        matchesGoldenFile('goldens/ui_c_title_$tag.png'),
      );
    });

    testWidgets('golden C: time e resumo em $tag', (tester) async {
      await _setSurface(tester);
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      final rng = Random(7);
      ctrl.state.trainerId = 42355;
      ctrl.state.team.add(Creature.create('charmander', 8, rng: rng));
      ctrl.state.team.add(Creature.create('squirtle', 9, rng: rng));
      ctrl.state.team.add(Creature.create('pikachu', 10, rng: rng));
      final species = ctrl.state.team.map((c) => c.species).toList();
      await tester.runAsync(() async {
        for (final sp in species) {
          await PaletteImageCache.imageFor(sp.iconAsset, sp.palette!);
          await PaletteImageCache.imageFor(sp.iconAsset, GbTones.list);
          await PaletteImageCache.imageFor(sp.frontAsset, sp.palette!);
          await PaletteImageCache.imageFor(sp.frontAsset, GbTones.list);
        }
      });
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(Gb.screenW, Gb.screenH),
            devicePixelRatio: 1,
          ),
          child: _capture(
            mode,
            Container(
              color: const Color(0xFF88A868),
              child: PauseOverlay(ctrl: ctrl),
            ),
          ),
        ),
      ));
      await tester.pump();
      ctrl.input.down(Btn.a);
      await tester.pump();
      await _precacheImages(tester, [
        for (final sp in species) sp.frontAsset,
        for (final sp in species) sp.iconAsset,
      ]);
      await tester.runAsync(() async {
        for (final sp in species) {
          await PaletteImageCache.imageFor(sp.iconAsset, sp.palette!);
          await PaletteImageCache.imageFor(sp.iconAsset, GbTones.list);
          await PaletteImageCache.imageFor(sp.frontAsset, sp.palette!);
          await PaletteImageCache.imageFor(sp.frontAsset, GbTones.list);
        }
      });
      await _waitPaletteImages(tester);
      await tester.pumpAndSettle();
      await expectLater(
        find.byKey(_goldenKey),
        matchesGoldenFile('goldens/ui_c_party_$tag.png'),
      );

      ctrl.input.down(Btn.a);
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await _waitPaletteImages(tester);
      expect(
        find.descendant(
          of: find.byType(CreatureSprite),
          matching: find.byType(RawImage),
        ),
        findsOneWidget,
        reason: 'sprite recolorido precisa estar carregado no resumo',
      );
      await expectLater(
        find.byKey(_goldenKey),
        matchesGoldenFile('goldens/ui_c_summary_$tag.png'),
      );
      ctrl.input.reset();
    });
  }
}
