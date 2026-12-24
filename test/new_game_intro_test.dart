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
      {bool girl = false}) async {
    for (var i = 0; i < 3; i++) {
      await press(tester, ctrl, Btn.a);
    }
    expect(find.text(Data.string('newgame_intro_3')), findsOneWidget);
    if (girl) await press(tester, ctrl, Btn.down);
    await press(tester, ctrl, Btn.a);
    expect(find.text(Data.string('newgame_your_name')), findsOneWidget);
  }

  testWidgets('fluxo completo: professor, gênero forte, nomes e início',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.startNewGame();

    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: NewGameIntro(ctrl: ctrl)));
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
  });

  testWidgets('SELECT troca a página e START confirma o nome em OK',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.startNewGame();
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: NewGameIntro(ctrl: ctrl)));
    await tester.pump();
    await toPlayerName(tester, ctrl);

    expect(find.text('a'), findsNothing);
    await press(tester, ctrl, Btn.select);
    expect(find.text('a'), findsOneWidget);
    await press(tester, ctrl, Btn.a);
    expect(find.text('1/7'), findsOneWidget);

    await press(tester, ctrl, Btn.start);
    await press(tester, ctrl, Btn.a);
    expect(find.text(Data.string('newgame_rival_name')), findsOneWidget);
  });

  testWidgets('gênero volta para a introdução e aceita depois voltar',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.startNewGame();
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: NewGameIntro(ctrl: ctrl)));
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await press(tester, ctrl, Btn.a);
    }
    await press(tester, ctrl, Btn.a);
    expect(find.text(Data.string('newgame_your_name')), findsOneWidget);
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

    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: NewGameIntro(ctrl: ctrl)));
    await tester.pump();

    await toPlayerName(tester, ctrl);
    await press(tester, ctrl, Btn.a);
    expect(find.text('1/7'), findsOneWidget);

    await press(tester, ctrl, Btn.b);
    expect(find.text('0/7'), findsOneWidget);

    await press(tester, ctrl, Btn.b);
    expect(find.text(Data.string('newgame_boy')), findsOneWidget);
    expect(find.text(Data.string('newgame_girl')), findsOneWidget);
  });
}
