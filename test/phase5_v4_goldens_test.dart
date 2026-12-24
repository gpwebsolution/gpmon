import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/town_map.dart';
import 'package:gpmon/ui/dialog_overlay.dart';
import 'package:gpmon/ui/ending_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/palette.dart';
import 'package:gpmon/ui/fx/palette_image.dart';
import 'package:gpmon/ui/gb.dart';
import 'package:gpmon/ui/new_game_intro.dart';
import 'package:gpmon/ui/slots_overlay.dart';
import 'package:gpmon/ui/title_screen.dart';
import 'package:gpmon/ui/town_map_view.dart';
import 'package:gpmon/ui/trainer_card_view.dart';
import 'package:gpmon/ui/fx/red_font.dart';

const _key = Key('phase5-v4-golden');

Future<void> _loadUiFonts() async {
  final loader = FontLoader('PixelifySans')
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Bold.ttf'));
  await loader.load();
}

Future<void> _surface(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(Gb.screenW, Gb.screenH);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Widget _capture(Widget child) => RepaintBoundary(
      key: _key,
      child: SizedBox(
        width: Gb.screenW,
        height: Gb.screenH,
        child: PaletteService.apply(PaletteMode.sgb, child),
      ),
    );

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
  }
}

Future<void> _shot(WidgetTester tester, String name) async {
  await _settle(tester);
  await tester.pump(const Duration(milliseconds: 20));
  await expectLater(
      find.byKey(_key), matchesGoldenFile('goldens/phase5/$name.png'));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await FxAtlas.load();
    await RedFont.load();
    await _loadUiFonts();
  });

  tearDown(PaletteImageCache.clear);

  testWidgets('golden Fase 5: título Red COR', (tester) async {
    await _surface(tester);
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: _capture(TitleScreen(ctrl: ctrl))));
    await _shot(tester, 'title_red_cor');
  });

  testWidgets('golden Fase 5: slots Red COR', (tester) async {
    await _surface(tester);
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.state.addCoins(10);
    ctrl.openSlots();
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: _capture(SlotsOverlay(ctrl: ctrl))));
    await _shot(tester, 'slots_red_cor');
    ctrl.closeSlots();
  });

  testWidgets('golden Fase 5: ficha do treinador COR', (tester) async {
    await _surface(tester);
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..playerName = 'RED'
      ..trainerId = 42355
      ..money = 3000
      ..playTimeSeconds = 7500;
    for (var i = 0; i < 4; i++) {
      ctrl.state.setBadge(i);
    }
    ctrl.state.dexSeen.addAll(['charmander', 'squirtle', 'pikachu']);
    ctrl.state.dexOwned.addAll(['charmander', 'pikachu']);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: _capture(Scaffold(body: TrainerCardView(state: ctrl.state))),
    ));
    await _shot(tester, 'trainer_card_cor');
  });

  testWidgets('golden Fase 5: troca COR', (tester) async {
    await _surface(tester);
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: _capture(DialogOverlay(
        ctrl: ctrl,
        req: DialogRequest(
          const ['Conectando...'],
          tradeGive: 'abra',
          tradeReceive: 'mrmime',
        ),
      )),
    ));
    await _shot(tester, 'trade_cor');
  });

  testWidgets('golden Fase 5: mapa-múndi COR', (tester) async {
    await _surface(tester);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: _capture(const ColoredBox(
        color: Color(0xFF181010),
        child: TownMapView(
          cursor: TownMapPoint(5, 5),
          nests: [TownMapPoint(3, 2), TownMapPoint(10, 8)],
        ),
      )),
    ));
    await _shot(tester, 'town_map_cor');
  });

  testWidgets('golden Fase 5: intro COR', (tester) async {
    await _surface(tester);
    final ctrl = GameController()..startNewGame();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: _capture(NewGameIntro(ctrl: ctrl))));
    await _shot(tester, 'intro_cor');
  });

  testWidgets('golden Fase 5: créditos COR', (tester) async {
    await _surface(tester);
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.openEnding();
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: _capture(EndingOverlay(ctrl: ctrl))));
    await tester.pump();
    ctrl.input.down(Btn.a);
    await tester.pump();
    await _settle(tester);
    await tester.pump(const Duration(milliseconds: 150));
    await expectLater(
        find.byKey(_key), matchesGoldenFile('goldens/phase5/ending_cor.png'));
    ctrl.input.reset();
  });
}
