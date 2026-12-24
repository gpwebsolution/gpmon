import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/ui/touch_controls.dart';

Widget _deck(Size size, InputRouter input) => MaterialApp(
      debugShowCheckedModeBanner: false,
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

  testWidgets('deck respeita barra de gestos e recortes laterais',
      (tester) async {
    const size = Size(393, 349);
    const safe = EdgeInsets.fromLTRB(10, 0, 12, 34);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MediaQuery(
        data: const MediaQueryData(size: size, padding: safe),
        child: Center(
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: MobileDeck(input: InputRouter()),
          ),
        ),
      ),
    ));

    final deck = tester.getRect(find.byType(MobileDeck));
    final content =
        tester.getRect(find.byKey(const Key('mobile-deck-content')));
    final start = tester.getRect(find.byType(StartSelect));
    final dpad = tester.getRect(find.byType(DPad));
    final actions = tester.getRect(find.byType(ActionButtons));

    // O conteúdo interno (e portanto os botões) fica dentro da área segura.
    expect(content.left, greaterThanOrEqualTo(deck.left + safe.left));
    expect(content.top, greaterThanOrEqualTo(deck.top + safe.top));
    expect(content.right, lessThanOrEqualTo(deck.right - safe.right));
    expect(content.bottom, lessThanOrEqualTo(deck.bottom - safe.bottom));

    expect(start.left, greaterThanOrEqualTo(deck.left + safe.left));
    expect(start.right, lessThanOrEqualTo(deck.right - safe.right));
    expect(dpad.left, greaterThanOrEqualTo(deck.left + safe.left));
    expect(actions.right, lessThanOrEqualTo(deck.right - safe.right));
    expect(dpad.bottom, lessThanOrEqualTo(deck.bottom - safe.bottom));
    expect(actions.bottom, lessThanOrEqualTo(deck.bottom - safe.bottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets('soltar o dedo, cancelar ou descartar o deck não prende direção',
      (tester) async {
    final input = InputRouter();
    await tester.pumpWidget(_deck(const Size(393, 349), input));
    final right = tester.getCenter(find.byIcon(Icons.keyboard_arrow_right));

    final g1 = await tester.startGesture(right);
    expect(input.heldDir, Dir.right);
    await g1.up();
    expect(input.heldDir, isNull);

    final g2 = await tester.startGesture(right);
    expect(input.heldDir, Dir.right);
    await g2.cancel();
    expect(input.heldDir, isNull);

    final g3 = await tester.startGesture(right);
    expect(input.heldDir, Dir.right);
    await tester.pumpWidget(const SizedBox());
    expect(input.heldDir, isNull, reason: 'dispose deve soltar a tecla');
    await g3.up();
    expect(tester.takeException(), isNull);
  });

  testWidgets('A e B dão feedback visual enquanto pressionados',
      (tester) async {
    final input = InputRouter();
    await tester.pumpWidget(_deck(const Size(393, 349), input));

    final scales = find.descendant(
      of: find.byType(ActionButtons),
      matching: find.byType(AnimatedScale),
    );
    expect(scales, findsNWidgets(2));
    final aScale = scales.at(1);
    expect(tester.widget<AnimatedScale>(aScale).scale, 1.0);

    final gesture = await tester.startGesture(tester.getCenter(aScale));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.widget<AnimatedScale>(aScale).scale, lessThan(1.0));

    await gesture.up();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.widget<AnimatedScale>(aScale).scale, 1.0);
    expect(tester.takeException(), isNull);
  });
}
