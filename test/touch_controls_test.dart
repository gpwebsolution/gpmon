import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/ui/touch_controls.dart';

void main() {
  testWidgets('StartSelect dispara START e SELECT', (tester) async {
    final input = InputRouter();
    final pressed = <Btn>[];
    input.onWorldPress = pressed.add;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(child: StartSelect(input: input, height: 30)),
      ),
    ));

    await tester.tap(find.text('START'));
    await tester.tap(find.text('SELECT'));

    expect(pressed, [Btn.start, Btn.select]);
  });

  testWidgets('StartSelect cabe em tela estreita', (tester) async {
    await tester.binding.setSurfaceSize(const Size(200, 80));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(child: StartSelect(input: InputRouter(), height: 24)),
      ),
    ));

    expect(tester.takeException(), isNull);
  });
}
