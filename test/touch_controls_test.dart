import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/ui/touch_controls.dart';

Widget _deck(Size size, InputRouter input) => MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: MobileDeck(input: input),
          ),
        ),
      ),
    );

void main() {
  testWidgets('deck retrato usa controles grandes em 393x349', (tester) async {
    await tester.pumpWidget(_deck(const Size(393, 349), InputRouter()));

    final dpad = tester.getSize(find.byType(DPad));
    final actions = tester.getSize(find.byType(ActionButtons));
    final start = tester.getSize(find.byType(StartSelect));

    expect(dpad.width, greaterThanOrEqualTo(160));
    expect(actions.width, greaterThanOrEqualTo(160));
    expect(start.height, greaterThanOrEqualTo(30));
    expect(tester.takeException(), isNull);
  });

  testWidgets('deck retrato não estoura em tela compacta', (tester) async {
    await tester.pumpWidget(_deck(const Size(320, 160), InputRouter()));

    final deck = tester.getRect(find.byType(MobileDeck));
    final dpad = tester.getRect(find.byType(DPad));
    final actions = tester.getRect(find.byType(ActionButtons));

    expect(dpad.width, greaterThanOrEqualTo(100));
    expect(dpad.right, lessThanOrEqualTo(actions.left));
    expect(actions.right, lessThanOrEqualTo(deck.right));
    expect(tester.takeException(), isNull);
  });
}
