import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/app_state.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/ui/dialog_overlay.dart';
import 'package:gpmon/ui/fx/red_font.dart';
import 'package:gpmon/ui/options_panel.dart';
import 'package:gpmon/ui/pause_overlay.dart';
import 'package:gpmon/ui/title_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await RedFont.load();
    final loader = FontLoader('PixelifySans')
      ..addFont(rootBundle.load('assets/fonts/PixelifySans-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/PixelifySans-Bold.ttf'));
    await loader.load();
  });

  setUp(() => Data.language = 'pt');

  Future<GameController> openPause(
    WidgetTester tester, {
    bool pokedex = false,
    void Function(GameController c)? setup,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(160, 144);
    addTearDown(tester.view.reset);
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.screens.resetTo(AppScreen.overworld);
    ctrl.screens.push(AppScreen.menu);
    ctrl.state.playerName = 'ANA';
    if (pokedex) ctrl.state.flags.add('event_got_pokedex');
    setup?.call(ctrl);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: PauseOverlay(key: UniqueKey(), ctrl: ctrl),
    ));
    await tester.pump();
    return ctrl;
  }

  testWidgets('START no título confirma o item atual como A', (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: TitleScreen(ctrl: ctrl)));
    await tester.pump();
    ctrl.input.down(Btn.start);
    await tester.pump();
    expect(ctrl.screens.top, AppScreen.newGameIntro);
  });

  testWidgets('menu Start sem Pokédex tem 6 itens e caixa 10x14',
      (tester) async {
    final ctrl = await openPause(tester);
    final box = tester.getRect(find.byKey(const Key('startBox')));
    expect(box.left, 80);
    expect(box.top, 0);
    expect(box.width, 80);
    expect(box.height, 112);

    for (final label in const [
      'POKéMON',
      'ITEM',
      'ANA',
      'SALVAR',
      'OPÇÕES',
      'SAIR',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('POKéDEX'), findsNothing);
    expect(find.text('VOAR'), findsNothing);
    expect(find.text('TÍTULO'), findsNothing);
    expect(find.text('FICHA'), findsNothing);
    expect(find.text('FECHAR'), findsNothing);

    final cursor = tester.getRect(find.byKey(const Key('startCursor')));
    expect(cursor.left, 88);
    expect(cursor.top, 16);
    expect(cursor.width, 8);
    expect(cursor.height, 8);
    expect(ctrl.screens.top, AppScreen.menu);
  });

  testWidgets('menu Start com Pokédex tem 7 itens e caixa 10x16',
      (tester) async {
    final ctrl = await openPause(tester, pokedex: true);
    final box = tester.getRect(find.byKey(const Key('startBox')));
    expect(box.left, 80);
    expect(box.top, 0);
    expect(box.width, 80);
    expect(box.height, 128);

    for (final label in const [
      'POKéDEX',
      'POKéMON',
      'ITEM',
      'ANA',
      'SALVAR',
      'OPÇÕES',
      'SAIR',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }

    var cursor = tester.getRect(find.byKey(const Key('startCursor')));
    expect(cursor.top, 16);
    ctrl.input.down(Btn.up);
    await tester.pump();
    cursor = tester.getRect(find.byKey(const Key('startCursor')));
    expect(cursor.top, 16 + 6 * 16.0);
    ctrl.input.down(Btn.down);
    await tester.pump();
    cursor = tester.getRect(find.byKey(const Key('startCursor')));
    expect(cursor.top, 16);
  });

  testWidgets('Pokédex no inventário também libera o item do menu',
      (tester) async {
    await openPause(
      tester,
      setup: (c) => c.state.items['pokedex'] = 1,
    );
    expect(find.text('POKéDEX'), findsOneWidget);
    final box = tester.getRect(find.byKey(const Key('startBox')));
    expect(box.height, 128);
  });

  testWidgets('B e START fecham o menu Start', (tester) async {
    final byB = await openPause(tester);
    byB.input.down(Btn.b);
    await tester.pump();
    expect(byB.screens.top, AppScreen.overworld);

    final byStart = await openPause(tester);
    byStart.input.down(Btn.start);
    await tester.pump();
    expect(byStart.screens.top, AppScreen.overworld);
  });

  testWidgets('B volta do jogador para o menu Start mantendo o cursor',
      (tester) async {
    final ctrl = await openPause(tester);
    ctrl.input.down(Btn.down);
    ctrl.input.down(Btn.down);
    ctrl.input.down(Btn.a);
    await tester.pump();
    expect(find.text(Data.string('card_title')), findsOneWidget);

    ctrl.input.down(Btn.b);
    await tester.pump();
    expect(find.byKey(const Key('startBox')), findsOneWidget);
    final cursor = tester.getRect(find.byKey(const Key('startCursor')));
    expect(cursor.top, 16 + 2 * 16.0);
  });

  testWidgets('OPÇÕES abre completo no jogo e B volta ao menu Start',
      (tester) async {
    final ctrl = await openPause(tester);
    for (var i = 0; i < 4; i++) {
      ctrl.input.down(Btn.down);
    }
    ctrl.input.down(Btn.a);
    await tester.pump();
    expect(find.byType(OptionsPanel), findsOneWidget);
    expect(find.text('PALETA'), findsOneWidget);
    expect(find.text('IDIOMA'), findsOneWidget);
    expect(find.text('VOLUME'), findsOneWidget);

    ctrl.input.down(Btn.b);
    await tester.pump();
    expect(find.byType(OptionsPanel), findsNothing);
    expect(find.byKey(const Key('startBox')), findsOneWidget);
    final cursor = tester.getRect(find.byKey(const Key('startCursor')));
    expect(cursor.top, 16 + 4 * 16.0);
  });

  testWidgets('POKéMON vazio apenas volta ao menu, como no Red',
      (tester) async {
    final ctrl = await openPause(tester);
    ctrl.input.down(Btn.a);
    await tester.pump();
    expect(find.byKey(const Key('startBox')), findsOneWidget);
    expect(find.byKey(const Key('startCursor')), findsOneWidget);
  });

  testWidgets('Safari mostra passos e bolas no canto superior esquerdo',
      (tester) async {
    await openPause(tester, setup: (c) {
      c.state
        ..mapId = 'safari_zone_center'
        ..flags.add('event_in_safari_zone')
        ..safariSteps = 502
        ..safariBalls = 30;
    });
    final box = tester.getRect(find.byKey(const Key('safariBox')));
    expect(box.left, 0);
    expect(box.top, 0);
    expect(box.width, 72);
    expect(box.height, 40);
    expect(find.text('502/500'), findsOneWidget);
    expect(find.text('BOLA×30'), findsOneWidget);
  });

  Future<int?> choose(WidgetTester tester, List<Btn> keys) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.screens.resetTo(AppScreen.overworld);
    ctrl.state.options['textSpeed'] = 'fast';
    int? chosen;
    ctrl.showDialog(
      const ['Escolher?'],
      choices: const ['SIM', 'NÃO'],
      onChoice: (i) => chosen = i,
    );
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: DialogOverlay(
        key: UniqueKey(),
        ctrl: ctrl,
        req: ctrl.dialog!,
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    for (final k in keys) {
      ctrl.input.down(k);
      await tester.pump();
    }
    return chosen;
  }

  testWidgets('SIM/NÃO: A confirma SIM, B devolve NÃO e cursor não dá a volta',
      (tester) async {
    expect(await choose(tester, [Btn.a]), 0);
    expect(await choose(tester, [Btn.b]), 1);
    expect(await choose(tester, [Btn.up, Btn.a]), 0);
    expect(await choose(tester, [Btn.down, Btn.down, Btn.a]), 1);
    expect(await choose(tester, [Btn.down, Btn.b]), 1);
  });
}
