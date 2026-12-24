import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/app_state.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/name_rater_overlay.dart';

NpcDef _npc(String textId) => NpcDef(
      id: 'npc_$textId',
      x: 1,
      y: 1,
      properties: {'textId': textId},
    );

GameController _controller() {
  final c = GameController();
  c.screens.resetTo(AppScreen.overworld);
  addTearDown(c.dispose);
  return c;
}

void _openPicker(GameController c) {
  c.interactNpc(_npc('TEXT_NAMERATERSHOUSE_NAME_RATER'));
  c.closeDialog(0);
  c.closeDialog(0);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(Data.load);

  test('pokémon do jogador pode ser avaliado e renomeado', () {
    final c = _controller();
    c.state.team.add(Creature.create('pidgey', 5)..nickname = 'VELHO');

    c.interactNpc(_npc('TEXT_NAMERATERSHOUSE_NAME_RATER'));
    expect(c.dialog!.choices, ['SIM', 'NÃO']);
    expect(c.dialog!.pages.single, contains('AVALIADOR'));
    c.closeDialog(0);

    expect(c.dialog!.pages.single, contains('Qual POKéMON'));
    c.closeDialog(0);
    expect(c.screens.top, AppScreen.nameRater);
    expect(c.nameRaterRenameIndex, isNull);

    c.selectNameRaterMon(0);
    expect(c.screens.top, AppScreen.dialog);
    expect(c.screens.contains(AppScreen.nameRater), isFalse);
    expect(c.dialog!.choices, ['SIM', 'NÃO']);
    expect(c.dialog!.pages.single, contains('VELHO'));
    expect(c.dialog!.pages.single, contains('decente'));
    c.closeDialog(0);

    expect(c.dialog!.pages.single, contains('novo nome'));
    c.closeDialog(0);
    expect(c.screens.top, AppScreen.nameRater);
    expect(c.nameRaterRenameIndex, 0);

    c.submitNameRaterName('  NOVO  ');
    expect(c.screens.top, AppScreen.dialog);
    expect(c.nameRaterRenameIndex, isNull);
    expect(c.state.team.single.nickname, 'NOVO');
    expect(c.dialog!.pages.single, contains('renomeado'));
    expect(c.dialog!.pages.single, contains('NOVO'));
  });

  test('recusar avaliação, renomeação ou seleção volta ao mundo', () {
    final c = _controller();
    c.state.team.add(Creature.create('pidgey', 5)..nickname = 'VELHO');

    c.interactNpc(_npc('TEXT_NAMERATERSHOUSE_NAME_RATER'));
    c.closeDialog(1);
    expect(c.dialog!.pages.single, contains('quando quiser'));
    c.closeDialog(0);
    expect(c.screens.top, AppScreen.overworld);

    _openPicker(c);
    c.cancelNameRater();
    expect(c.screens.contains(AppScreen.nameRater), isFalse);
    expect(c.dialog!.pages.single, contains('quando quiser'));
    c.closeDialog(0);
    expect(c.screens.top, AppScreen.overworld);

    _openPicker(c);
    c.selectNameRaterMon(0);
    c.closeDialog(1);
    expect(c.dialog!.pages.single, contains('quando quiser'));
    c.closeDialog(0);
    expect(c.screens.top, AppScreen.overworld);
    expect(c.state.team.single.nickname, 'VELHO');
  });

  test('sem pokémon o avaliador não abre a equipe', () {
    final c = _controller();
    c.interactNpc(_npc('TEXT_NAMERATERSHOUSE_NAME_RATER'));
    c.closeDialog(0);
    expect(c.dialog!.pages.last, contains('quando quiser'));
    c.closeDialog(0);
    expect(c.screens.top, AppScreen.overworld);
  });

  test('pokémon recebido em troca tem OT estrangeiro e é impecável', () {
    final c = _controller();
    final trade = Data.trades['marcel']!;
    c.state.team.add(Creature.create('abra', 12)..nickname = 'MEUABRA');

    c.interactNpc(_npc(trade.textId!));
    c.closeDialog(0);
    c.closeDialog(0);
    final received = c.state.team.single;
    expect(received.otName, '<TRAINER>');
    expect(received.isOriginalTrainer(c.state.playerName, c.state.trainerId),
        isFalse);

    _openPicker(c);
    c.selectNameRaterMon(0);
    expect(c.dialog!.pages.single, contains('impecável'));
    expect(c.dialog!.choices, isEmpty);
    expect(received.nickname, 'MARCEL');
    expect(c.screens.contains(AppScreen.nameRater), isFalse);
    c.closeDialog(0);
    expect(c.screens.top, AppScreen.overworld);
  });

  test('OT vazio/zero de save antigo continua sendo do jogador', () {
    final old = Creature.fromJson({'species': 'pidgey'});
    expect(old.otName, isEmpty);
    expect(old.otId, 0);
    expect(old.isOriginalTrainer('ASH', 12345), isTrue);

    final traded = Creature.create('mrmime', 12)
      ..otName = '<TRAINER>'
      ..otId = 1234;
    final roundTrip = Creature.fromJson(traded.toJson());
    expect(roundTrip.otName, '<TRAINER>');
    expect(roundTrip.otId, 1234);
    expect(roundTrip.isOriginalTrainer('ASH', 1234), isFalse);
    expect(roundTrip.isOriginalTrainer('<TRAINER>', 1234), isTrue);
  });

  testWidgets('overlay lista a equipe e aceita o teclado de apelido',
      (tester) async {
    final c = _controller();
    for (var i = 0; i < 6; i++) {
      c.state.team.add(Creature.create('pidgey', 5 + i));
    }
    _openPicker(c);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: NameRaterOverlay(ctrl: c)),
    ));
    await tester.pump();
    expect(find.text('POKéMON'), findsOneWidget);
    expect(find.text('1/6'), findsOneWidget);
    expect(tester.takeException(), isNull);

    c.selectNameRaterMon(0);
    c.closeDialog(0);
    c.closeDialog(0);
    expect(c.nameRaterRenameIndex, 0);

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(body: NameRaterOverlay(ctrl: c)),
    ));
    await tester.pump();
    expect(find.text('NOVO APELIDO'), findsOneWidget);
    expect(find.text('0/7'), findsOneWidget);

    c.input.down(Btn.a);
    await tester.pump();
    expect(find.text('1/7'), findsOneWidget);
    c.input.down(Btn.b);
    await tester.pump();
    expect(find.text('0/7'), findsOneWidget);

    c.input.down(Btn.select);
    await tester.pump();
    expect(find.text('a'), findsOneWidget);
    c.input.down(Btn.a);
    await tester.pump();
    c.input.down(Btn.start);
    await tester.pump();
    c.input.down(Btn.a);
    await tester.pump();
    expect(c.state.team.first.nickname, 'a');
    expect(tester.takeException(), isNull);
    c.input.reset();
  });
}
