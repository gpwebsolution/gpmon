import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/ui/boot_splash.dart';
import 'package:gpmon/ui/dialog_overlay.dart';
import 'package:gpmon/ui/ending_overlay.dart';
import 'package:gpmon/ui/fx/palette_image.dart';
import 'package:gpmon/ui/new_game_intro.dart';
import 'package:gpmon/ui/slots_overlay.dart';
import 'package:gpmon/ui/title_screen.dart';
import 'package:gpmon/ui/trade_animation.dart';

Future<void> _loadUiFonts() async {
  final loader = FontLoader('PixelifySans')
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Bold.ttf'));
  await loader.load();
}

Set<String> _paletteAssets(WidgetTester tester) => tester
    .widgetList<PaletteImage>(find.byType(PaletteImage))
    .map((w) => w.asset)
    .toSet();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await _loadUiFonts();
  });

  tearDown(PaletteImageCache.clear);

  testWidgets('título integra arte nativa e preserva o logo GPMON',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: TitleScreen(ctrl: ctrl)));
    final assets = _paletteAssets(tester);
    expect(assets, contains('assets/images/ui/title_player.png'));
    final logo = tester.widget<Image>(find.byWidgetPredicate(
      (w) =>
          w is Image &&
          w.image is AssetImage &&
          (w.image as AssetImage).assetName == 'assets/images/logo.png',
    ));
    expect(logo.image, isA<AssetImage>());
  });

  testWidgets('splash integra artes nativas mantendo a pokébola',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        debugShowCheckedModeBanner: false, home: BootSplash()));
    expect(find.text('CARREGANDO...'), findsOneWidget);
    final images = tester
        .widgetList<Image>(find.byType(Image))
        .map((w) => (w.image as AssetImage).assetName)
        .toSet();
    expect(
        images,
        containsAll({
          'assets/images/logo.png',
          'assets/images/pokeball.png',
        }));
  });

  testWidgets('intro usa cenas nativas e alterna Nidorino/Jigglypuff',
      (tester) async {
    final ctrl = GameController()..startNewGame();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: NewGameIntro(ctrl: ctrl)));
    expect(
        _paletteAssets(tester),
        containsAll({
          'assets/images/ui/intro_gengar.png',
          'assets/images/ui/intro_red_nidorino_1.png',
        }));
    ctrl.input.down(Btn.a);
    await tester.pump();
    expect(_paletteAssets(tester),
        contains('assets/images/ui/intro_red_nidorino_2.png'));
    ctrl.input.down(Btn.a);
    await tester.pump();
    expect(_paletteAssets(tester),
        contains('assets/images/ui/intro_red_nidorino_3.png'));
    ctrl.input.down(Btn.a); // gênero
    await tester.pump();
    expect(_paletteAssets(tester),
        contains('assets/images/overworld/player_red.png'));
    ctrl.input.reset();
  });

  testWidgets('créditos exibem THE END nativo e parada com paletas',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.openEnding();
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: EndingOverlay(ctrl: ctrl)));
    ctrl.input.down(Btn.a);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(EndingOverlay), findsOneWidget);
    final assets = _paletteAssets(tester);
    expect(assets, contains('assets/images/ui/credits_the_end.png'));
    final sprites = tester
        .widgetList<PaletteImage>(find.byType(PaletteImage))
        .where((w) => w.asset.contains('/pokemon/'))
        .toList();
    expect(sprites, isNotEmpty);
    expect(sprites.map((w) => w.palette).toSet().length, greaterThan(1));
    ctrl.input.reset();
  });

  testWidgets('caça-níqueis desconta aposta, gira e fecha com B',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.state.addItem('coin_case', 1);
    ctrl.state.addCoins(10);
    ctrl.openSlots();
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: SlotsOverlay(ctrl: ctrl)));
    ctrl.input.down(Btn.a);
    await tester.pump();
    expect(ctrl.state.coins, 7);
    expect(find.byType(SlotsOverlay), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1800));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 90));
    }
    expect(ctrl.state.coins, greaterThanOrEqualTo(7));
    ctrl.input.down(Btn.b);
    await tester.pump();
    expect(ctrl.slotsOpen, isFalse);
    ctrl.input.reset();
  });

  testWidgets('diálogo de troca usa a animação nativa de Game Boys',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: DialogOverlay(
        ctrl: ctrl,
        req: DialogRequest(
          const ['Conectando...'],
          tradeGive: 'abra',
          tradeReceive: 'mrmime',
        ),
      ),
    ));
    await tester.pump();
    expect(find.byType(TradeAnimation), findsOneWidget);
    expect(
        _paletteAssets(tester),
        containsAll({
          'assets/images/ui/trade_game_boy.png',
          'assets/images/ui/trade_link_cable.png',
          'assets/images/ui/trade_bubble.png',
          'assets/images/ui/trade_cable_ball.png',
        }));
    await tester.pump(const Duration(milliseconds: 200));
  });
}
