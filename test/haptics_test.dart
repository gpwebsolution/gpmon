import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/haptics.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/ui/gb.dart';
import 'package:gpmon/ui/options_panel.dart';

void main() {
  setUp(Haptics.reset);
  tearDown(Haptics.reset);

  test('enabled=false não chama o backend', () async {
    var calls = 0;
    Haptics.backend = () async => calls++;

    Haptics.enabled = false;
    await Haptics.light();
    expect(calls, 0);

    Haptics.enabled = true;
    await Haptics.light();
    expect(calls, 1);
  });

  test('opção VIBRAÇÃO padrão ligada e alterna com o estado', () {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);

    expect(ctrl.vibration, isTrue);
    expect(Haptics.enabled, isTrue);

    ctrl.toggleVibration();
    expect(ctrl.vibration, isFalse);
    expect(ctrl.state.options['vibration'], isFalse);
    expect(Haptics.enabled, isFalse);

    ctrl.toggleVibration();
    expect(ctrl.vibration, isTrue);
    expect(Haptics.enabled, isTrue);
  });

  test('A/B/direção geram haptic; repetição e START/SELECT não', () {
    var calls = 0;
    Haptics.backend = () async => calls++;
    final ctrl = GameController();
    addTearDown(ctrl.dispose);

    ctrl.input.down(Btn.a);
    ctrl.input.up(Btn.a);
    expect(calls, 1);

    ctrl.input.down(Btn.b);
    ctrl.input.up(Btn.b);
    expect(calls, 2);

    ctrl.input.down(Btn.a, repeat: true);
    ctrl.input.up(Btn.a);
    expect(calls, 2, reason: 'repetição não deve vibrar');

    ctrl.input.down(Btn.right);
    ctrl.input.up(Btn.right);
    expect(calls, 3);

    ctrl.input.down(Btn.start);
    ctrl.input.up(Btn.start);
    ctrl.input.down(Btn.select);
    ctrl.input.up(Btn.select);
    expect(calls, 3, reason: 'START/SELECT não vibram');
  });

  testWidgets('painel de acesso liga e desliga VIBRAÇÃO', (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: GbScaled(
        child: OptionsPanel(
            ctrl: ctrl, mode: OptionsPanelMode.settings, onClose: () {}),
      ),
    ));

    for (var i = 0; i < 13; i++) {
      ctrl.input.down(Btn.down);
    }
    ctrl.input.down(Btn.a);
    await tester.pump();
    expect(find.text('ACESSO'), findsOneWidget);

    // CONTRASTE -> FONTE -> FLASHES -> VIBRAÇÃO
    for (var i = 0; i < 3; i++) {
      ctrl.input.down(Btn.down);
    }
    await tester.pump();
    expect(find.text('VIBRAÇÃO'), findsWidgets);
    expect(ctrl.vibration, isTrue);

    ctrl.input.down(Btn.right);
    await tester.pump();
    expect(ctrl.vibration, isFalse);
    expect(Haptics.enabled, isFalse);
    expect(find.text('NÃO'), findsWidgets);

    ctrl.input.reset();
    expect(tester.takeException(), isNull);
  });
}
