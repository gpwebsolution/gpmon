import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/ui/dialog_overlay.dart';
import 'package:gpmon/ui/fx/native_sheet.dart';
import 'package:gpmon/ui/fx/palette_image.dart';
import 'package:gpmon/ui/fx/phase5_palettes.dart';
import 'package:gpmon/ui/new_game_intro.dart';
import 'package:gpmon/ui/slots_overlay.dart';
import 'package:gpmon/ui/title_screen.dart';
import 'package:gpmon/ui/trainer_card_view.dart';

Future<void> _loadUiFonts() async {
  final loader = FontLoader('PixelifySans')
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Bold.ttf'));
  await loader.load();
}

const _redMon = [
  Color(0xFFFFEFFF),
  Color(0xFFFFA55A),
  Color(0xFFD65231),
  Color(0xFF181010),
];
const _blueMon = [
  Color(0xFFFFEFFF),
  Color(0xFF94A5DE),
  Color(0xFF5A7BBD),
  Color(0xFF181010),
];
const _badge = [
  Color(0xFFFFEFFF),
  Color(0xFFF7B58C),
  Color(0xFF5A7BBD),
  Color(0xFF181010),
];
const _yellowMon = [
  Color(0xFFFFEFFF),
  Color(0xFFFFE773),
  Color(0xFFD6A500),
  Color(0xFF181010),
];
const _mew = [
  Color(0xFFFFEFFF),
  Color(0xFFF7B58C),
  Color(0xFF84739C),
  Color(0xFF181010),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await _loadUiFonts();
  });

  tearDown(PaletteImageCache.clear);

  test('paletas SGB da Fase 5 espelham sgb_palettes.asm', () {
    expect(Phase5Palettes.mew, _mew);
    expect(Phase5Palettes.redMon, _redMon);
    expect(Phase5Palettes.blueMon, _blueMon);
    expect(Phase5Palettes.badge, _badge);
    expect(Phase5Palettes.yellowMon, _yellowMon);
  });

  testWidgets('título usa MEWMON no jogador e logo GPMON', (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: TitleScreen(ctrl: ctrl)));
    PaletteImage asset(String name) => tester
        .widgetList<PaletteImage>(find.byType(PaletteImage))
        .firstWhere((w) => w.asset == name);
    expect(
        asset('assets/images/ui/title_player.png').palette, Phase5Palettes.mew);
    final logo = tester.widget<Image>(find.byWidgetPredicate((w) =>
        w is Image &&
        w.image is AssetImage &&
        (w.image as AssetImage).assetName == 'assets/images/logo.png'));
    expect(logo.image, isA<AssetImage>());
  });

  testWidgets('slots vermelhos usam slots2/3/4 do Red e fundo slots1',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.openSlots();
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: SlotsOverlay(ctrl: ctrl)));
    await tester.pump();
    final bg = tester
        .widgetList<PaletteImage>(find.byType(PaletteImage))
        .firstWhere((w) => w.asset.endsWith('slots_red_bg.png'));
    expect(bg.palette, Phase5Palettes.slots1);
    final reels = tester
        .widgetList<NativeSheetImage>(find.byType(NativeSheetImage))
        .where((w) => w.asset.endsWith('slots_red_2.png'))
        .toList();
    expect(reels.map((w) => w.palette).toSet(), {
      Phase5Palettes.slots2,
      Phase5Palettes.slots3,
      Phase5Palettes.slots4,
    });
  });

  testWidgets('troca usa MEWMON nos Game Boys/cabo e espécie nos monstrinhos',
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
    final assets = tester.widgetList<PaletteImage>(find.byType(PaletteImage));
    for (final name in [
      'trade_game_boy.png',
      'trade_link_cable.png',
      'trade_bubble.png',
      'trade_cable_ball.png',
    ]) {
      expect(
        assets
            .where((w) => w.asset.endsWith(name))
            .every((w) => w.palette == Phase5Palettes.mew),
        isTrue,
        reason: '$name deve usar PAL_MEWMON',
      );
    }
    expect(
      assets
          .firstWhere((w) => w.asset == Data.species['abra']!.frontAsset)
          .palette,
      Data.species['abra']!.palette,
    );
  });

  testWidgets('ficha do treinador usa MEWMON e paletas de insígnia do Red',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(
      MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(body: TrainerCardView(state: ctrl.state))),
    );
    await tester.pump();
    final sheets =
        tester.widgetList<NativeSheetImage>(find.byType(NativeSheetImage));
    for (final name in [
      'trainer_info.png',
      'blank_leader_names.png',
      'badge_numbers.png',
      'circle_tile.png',
    ]) {
      expect(
        sheets
            .where((w) => w.asset.endsWith(name))
            .every((w) => w.palette == Phase5Palettes.mew),
        isTrue,
        reason: '$name deve usar PAL_MEWMON',
      );
    }
    final badges = sheets
        .where((w) => w.asset.endsWith('badges.png'))
        .map((w) => w.palette)
        .toList();
    expect(badges, [
      Phase5Palettes.mew,
      Phase5Palettes.badge,
      Phase5Palettes.yellowMon,
      Phase5Palettes.badge,
      Phase5Palettes.redMon,
      Phase5Palettes.yellowMon,
      Phase5Palettes.redMon,
      Phase5Palettes.badge,
    ]);
  });

  testWidgets('intro usa paleta da espécie em Nidorino/Gengar/Jigglypuff',
      (tester) async {
    final ctrl = GameController()..startNewGame();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: NewGameIntro(ctrl: ctrl)));
    await tester.pump();
    PaletteImage asset(String name) => tester
        .widgetList<PaletteImage>(find.byType(PaletteImage))
        .firstWhere((w) => w.asset.endsWith(name));
    expect(asset('intro_gengar.png').palette, Data.species['gengar']!.palette);
    expect(asset('intro_red_nidorino_1.png').palette,
        Data.species['nidorino']!.palette);
    ctrl.input.reset();
  });
}
