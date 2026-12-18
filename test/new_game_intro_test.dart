import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/ui/new_game_intro.dart';

void main() {
  setUpAll(() async {
    await Data.load();
  });

  Future<void> press(WidgetTester tester, GameController ctrl, Btn b) async {
    ctrl.input.down(b);
    await tester.pump();
  }

  Future<void> toPlayerName(WidgetTester tester, GameController ctrl,
      {bool girl = false, bool blue = false}) async {
    for (var i = 0; i < 3; i++) {
      await press(tester, ctrl, Btn.a);
    }
    expect(find.text(Data.string('newgame_intro_3')), findsOneWidget);
    if (girl) await press(tester, ctrl, Btn.down);
    await press(tester, ctrl, Btn.a);
    expect(find.text(Data.string('newgame_version')), findsOneWidget);
    expect(find.text(Data.string('newgame_red')), findsOneWidget);
    expect(find.text(Data.string('newgame_blue')), findsOneWidget);
    if (blue) await press(tester, ctrl, Btn.right);
    await press(tester, ctrl, Btn.a);
    expect(find.text(Data.string('newgame_your_name')), findsOneWidget);
  }

  testWidgets('fluxo completo: professor, gênero forte, nomes e início',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.startNewGame();

    await tester.pumpWidget(MaterialApp(home: NewGameIntro(ctrl: ctrl)));
    await tester.pump();
    expect(find.text(Data.string('newgame_intro_1')), findsOneWidget);

    await toPlayerName(tester, ctrl, girl: true);

    // Digita "A", desce até a linha de ações (cai em OK) e confirma.
    await press(tester, ctrl, Btn.a);
    expect(find.text('1/7'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await press(tester, ctrl, Btn.down);
    }
    await press(tester, ctrl, Btn.a);
    expect(find.text(Data.string('newgame_rival_name')), findsOneWidget);

    // Rival "B": anda uma coluna e confirma.
    await press(tester, ctrl, Btn.right);
    await press(tester, ctrl, Btn.a);
    expect(find.text('1/7'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await press(tester, ctrl, Btn.down);
    }
    await press(tester, ctrl, Btn.a);

    expect(ctrl.inGame, isFalse);
    await press(tester, ctrl, Btn.a);

    expect(ctrl.inGame, isTrue);
    expect(ctrl.state.playerName, 'A');
    expect(ctrl.state.rivalName, 'B');
    expect(ctrl.state.gender, 'girl');
    expect(ctrl.state.gameVersion, 'red');
  });

  testWidgets('escolher a versão Azul inicia o jogo com gameVersion blue',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.startNewGame();

    await tester.pumpWidget(MaterialApp(home: NewGameIntro(ctrl: ctrl)));
    await tester.pump();
    await toPlayerName(tester, ctrl, blue: true);

    await press(tester, ctrl, Btn.a);
    for (var i = 0; i < 5; i++) {
      await press(tester, ctrl, Btn.down);
    }
    await press(tester, ctrl, Btn.a);

    await press(tester, ctrl, Btn.a);
    for (var i = 0; i < 5; i++) {
      await press(tester, ctrl, Btn.down);
    }
    await press(tester, ctrl, Btn.a);
    await press(tester, ctrl, Btn.a);

    expect(ctrl.inGame, isTrue);
    expect(ctrl.state.gameVersion, 'blue');
  });

  testWidgets('versão volta para o gênero e gênero aceita depois voltar',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.startNewGame();
    await tester.pumpWidget(MaterialApp(home: NewGameIntro(ctrl: ctrl)));
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await press(tester, ctrl, Btn.a);
    }
    await press(tester, ctrl, Btn.a);
    expect(find.text(Data.string('newgame_version')), findsOneWidget);
    await press(tester, ctrl, Btn.b);
    expect(find.text(Data.string('newgame_girl')), findsOneWidget);
    await press(tester, ctrl, Btn.a);
    await press(tester, ctrl, Btn.b);
    expect(find.text(Data.string('newgame_girl')), findsOneWidget);
  });

  testWidgets('B apaga o último caractere e volta quando o nome está vazio',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.startNewGame();

    await tester.pumpWidget(MaterialApp(home: NewGameIntro(ctrl: ctrl)));
    await tester.pump();

    await toPlayerName(tester, ctrl);
    await press(tester, ctrl, Btn.a);
    expect(find.text('1/7'), findsOneWidget);

    await press(tester, ctrl, Btn.b);
    expect(find.text('0/7'), findsOneWidget);

    await press(tester, ctrl, Btn.b);
    expect(find.text(Data.string('newgame_version')), findsOneWidget);
    await press(tester, ctrl, Btn.b);
    expect(find.text(Data.string('newgame_boy')), findsOneWidget);
    expect(find.text(Data.string('newgame_girl')), findsOneWidget);
  });
}
