import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/ui/gb.dart';
import 'package:gpmon/ui/pause_overlay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    final loader = FontLoader('PixelifySans')
      ..addFont(rootBundle.load('assets/fonts/PixelifySans-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/PixelifySans-Bold.ttf'));
    await loader.load();
  });

  Future<GameController> openPause(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(540, 780);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    final mon = Creature.create('bulbasaur', 8);
    mon.status = Status.burn;
    mon.hp = mon.maxHp ~/ 2;
    ctrl.state.team.add(mon);
    ctrl.state.playerName = 'ANA';
    ctrl.state.trainerId = 42;
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: PauseOverlay(ctrl: ctrl)));
    await tester.pump();
    return ctrl;
  }

  testWidgets('lista do time mostra o status do Red', (tester) async {
    final ctrl = await openPause(tester);

    ctrl.input.down(Btn.a);
    await tester.pump();

    expect(find.text('BRN'), findsOneWidget);
    expect(find.textContaining(Data.string('stat_level')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('resumo mostra status, OT, ID e atributo especial',
      (tester) async {
    final ctrl = await openPause(tester);

    ctrl.input.down(Btn.a);
    await tester.pump();
    ctrl.input.down(Btn.a);
    await tester.pump();

    expect(find.text('BRN'), findsOneWidget);
    expect(find.textContaining('ANA'), findsOneWidget);
    expect(find.textContaining('00042'), findsOneWidget);
    expect(find.textContaining(Data.string('stat_special')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('status OK aparece para criatura saudável', (tester) async {
    final ctrl = await openPause(tester);
    ctrl.state.team.first
      ..status = Status.none
      ..hp = ctrl.state.team.first.maxHp;

    ctrl.input.down(Btn.a);
    await tester.pump();

    expect(find.text(statusLabel(Status.none)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
