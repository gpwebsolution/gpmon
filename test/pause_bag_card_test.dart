import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/pause_overlay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
  });

  Future<GameController> openPause(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(540, 780);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.state.team.add(Creature.create('bulbasaur', 8));
    ctrl.state.items
      ..['potion'] = 1
      ..['poke_ball'] = 1
      ..['tm01'] = 1
      ..['chave_vila'] = 1;
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: PauseOverlay(ctrl: ctrl)));
    await tester.pump();
    return ctrl;
  }

  testWidgets('mochila separa os bolsos e troca com esquerda/direita',
      (tester) async {
    final ctrl = await openPause(tester);

    ctrl.input.down(Btn.down);
    ctrl.input.down(Btn.a);
    await tester.pump();
    expect(find.text('< ITENS >'), findsOneWidget);

    ctrl.input.down(Btn.right);
    await tester.pump();
    expect(find.text('< POKé BOLAS >'), findsOneWidget);

    ctrl.input.down(Btn.right);
    await tester.pump();
    expect(find.text('< MÁQUINAS >'), findsOneWidget);

    ctrl.input.down(Btn.right);
    await tester.pump();
    expect(find.text('< CHAVE >'), findsOneWidget);

    ctrl.input.down(Btn.left);
    await tester.pump();
    expect(find.text('< MÁQUINAS >'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ficha do treinador mostra nome, ID e insígnias', (tester) async {
    final ctrl = await openPause(tester);
    ctrl.state.playerName = 'ANA';
    ctrl.state.trainerId = 42;

    for (var i = 0; i < 2; i++) {
      ctrl.input.down(Btn.down);
    }
    ctrl.input.down(Btn.a);
    await tester.pump();

    expect(find.text(Data.string('card_title')), findsOneWidget);
    expect(find.text('ANA'), findsOneWidget);
    expect(find.textContaining('00042'), findsOneWidget);
    expect(find.textContaining('INSÍGNIAS'), findsOneWidget);

    ctrl.input.down(Btn.b);
    await tester.pump();
    expect(find.text(Data.string('card_title')), findsNothing);
    expect(find.textContaining('00042'), findsNothing);
    expect(find.text('ANA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
