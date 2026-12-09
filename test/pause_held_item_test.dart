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

  testWidgets('mochila dá uma baga a uma criatura', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(540, 780);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.state.team.add(Creature.create('brasito', 8));
    ctrl.state.items['oran_berry'] = 1;

    await tester.pumpWidget(MaterialApp(home: PauseOverlay(ctrl: ctrl)));
    await tester.pump();

    ctrl.input.down(Btn.down);
    ctrl.input.down(Btn.a);
    await tester.pump();
    ctrl.input.down(Btn.a);
    await tester.pump();
    ctrl.input.down(Btn.a);
    await tester.pump();

    expect(ctrl.state.team.first.heldItem, 'oran_berry');
    expect(ctrl.state.itemCount('oran_berry'), 0);
    expect(tester.takeException(), isNull);
  });
}
