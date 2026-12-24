import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/app_state.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/world/map_models.dart';
import 'package:gpmon/ui/dialog_overlay.dart';

void main() {
  testWidgets('showDialog ignora páginas vazias e não abre overlay',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.screens.resetTo(AppScreen.overworld);
    var done = false;
    ctrl.showDialog(const ['', '   '], onDone: () => done = true);
    expect(ctrl.dialog, isNull);
    expect(ctrl.screens.top, AppScreen.overworld);
    await tester.pump();
    expect(done, isTrue);
  });

  testWidgets('showDialog com escolhas e páginas vazias usa fallback',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.screens.resetTo(AppScreen.overworld);
    ctrl.showDialog(const [''], choices: const ['SIM', 'NÃO']);
    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.pages, const ['...']);
    expect(ctrl.screens.top, AppScreen.dialog);
  });

  testWidgets('showDialogAsync com páginas vazias completa com null',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.screens.resetTo(AppScreen.overworld);
    final future = ctrl.showDialogAsync(const []);
    await tester.pump();
    expect(await future, isNull);
  });

  testWidgets('DialogOverlay com lista vazia não lança RangeError',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.input.reset();
    await tester.pumpWidget(MaterialApp(
      home: DialogOverlay(ctrl: ctrl, req: DialogRequest(const [])),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('oponente do Cabo Link responde ! nos dois mapas',
      (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.screens.resetTo(AppScreen.overworld);
    for (final textId in const [
      'TEXT_COLOSSEUM_OPPONENT',
      'TEXT_TRADECENTER_OPPONENT',
    ]) {
      ctrl.interactNpc(NpcDef(
        id: 'opponent',
        x: 0,
        y: 0,
        properties: {'textId': textId},
      ));
      expect(ctrl.dialog, isNotNull, reason: textId);
      expect(ctrl.dialog!.pages, const ['!'], reason: textId);
      expect(ctrl.screens.top, AppScreen.dialog, reason: textId);
      ctrl.closeDialog(0);
      expect(ctrl.dialog, isNull, reason: textId);
      expect(ctrl.screens.top, AppScreen.overworld, reason: textId);
    }
  });

  testWidgets('START+B segurado por 2s destrava diálogo preso', (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.screens.resetTo(AppScreen.overworld);
    ctrl.showDialog(const ['Travado']);
    expect(ctrl.screens.top, AppScreen.dialog);
    ctrl.input.down(Btn.start);
    ctrl.input.down(Btn.b);
    await tester.pump(const Duration(seconds: 2));
    expect(ctrl.dialog, isNull);
    expect(ctrl.screens.top, AppScreen.overworld);
    ctrl.input.up(Btn.start);
    ctrl.input.up(Btn.b);
  });
}
