import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/ui/touch_controls.dart';

Widget _pad(InputRouter input) => MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 150,
            height: 150,
            child: DPad(input: input, size: 150),
          ),
        ),
      ),
    );

void main() {
  test('zona morta central não pressiona direção', () {
    expect(dpadButtonFor(Offset.zero), isNull);
    expect(dpadButtonFor(const Offset(0.2, 0.2)), isNull);
    expect(dpadButtonFor(const Offset(0.1, -0.3)), isNull);
  });

  test('direções e diagonais usam o eixo dominante', () {
    expect(dpadButtonFor(const Offset(0.8, 0)), Btn.right);
    expect(dpadButtonFor(const Offset(-0.8, 0)), Btn.left);
    expect(dpadButtonFor(const Offset(0, 0.8)), Btn.down);
    expect(dpadButtonFor(const Offset(0, -0.8)), Btn.up);
    expect(dpadButtonFor(const Offset(0.8, 0.5)), Btn.right);
    expect(dpadButtonFor(const Offset(-0.5, 0.8)), Btn.down);
    expect(dpadButtonFor(const Offset(0.5, -0.8)), Btn.up);
  });

  testWidgets('deslizar troca de direção sem soltar e solta no fim',
      (tester) async {
    final input = InputRouter();
    await tester.pumpWidget(_pad(input));
    final rect = tester.getRect(find.byType(DPad));

    final gesture = await tester.startGesture(rect.center);
    expect(input.heldDir, isNull, reason: 'centro = zona morta');

    await gesture.moveTo(rect.center + const Offset(60, 0));
    expect(input.heldDir, Dir.right);
    await gesture.moveTo(rect.center + const Offset(0, -60));
    expect(input.heldDir, Dir.up);
    await gesture.moveTo(rect.center + const Offset(-60, 0));
    expect(input.heldDir, Dir.left);
    await gesture.moveTo(rect.center + const Offset(0, 60));
    expect(input.heldDir, Dir.down);

    await gesture.up();
    expect(input.heldDir, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cancelar o toque no D-Pad solta a direção', (tester) async {
    final input = InputRouter();
    await tester.pumpWidget(_pad(input));
    final rect = tester.getRect(find.byType(DPad));

    final gesture = await tester.startGesture(rect.center);
    await gesture.moveTo(rect.center + const Offset(60, 0));
    expect(input.heldDir, Dir.right);
    await gesture.cancel();
    expect(input.heldDir, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('D-Pad deslizante e A/B funcionam em multitoque', (tester) async {
    final input = InputRouter();
    final pressed = <Btn>[];
    input.onWorldPress = pressed.add;
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              width: 150,
              height: 150,
              child: DPad(input: input, size: 150),
            ),
            SizedBox(
              width: 150,
              height: 150,
              child: ActionButtons(input: input, size: 150),
            ),
          ]),
        ),
      ),
    ));

    final dpad = tester.getRect(find.byType(DPad));
    final gPad = await tester.startGesture(dpad.center);
    await gPad.moveTo(dpad.center + const Offset(60, 0));
    expect(input.heldDir, Dir.right);

    final gA = await tester.startGesture(tester.getCenter(find.text('A')));
    expect(pressed, contains(Btn.a));
    expect(input.heldDir, Dir.right, reason: 'A não pode soltar o D-Pad');

    await gA.up();
    expect(input.heldDir, Dir.right);
    await gPad.up();
    expect(input.heldDir, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('direção segurada no D-Pad não repete ao abrir uma UI',
      (tester) async {
    final input = InputRouter();
    await tester.pumpWidget(_pad(input));
    final rect = tester.getRect(find.byType(DPad));

    final gesture = await tester.startGesture(rect.center);
    await gesture.moveTo(rect.center + const Offset(60, 0));
    expect(input.heldDir, Dir.right);

    final ui = <Btn>[];
    input.push(ui.add);
    expect(input.heldDir, isNull);
    await tester.pump(const Duration(seconds: 1));
    expect(ui, isEmpty, reason: 'sem novo toque não pode haver input fantasma');
    await gesture.up();
  });
}
