import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/key_bindings.dart';
import 'package:gpmon/game/options.dart';

void main() {
  test('mapeamento padrão e overrides persistem', () {
    final options = <String, dynamic>{};
    final bindings = KeyBindings.fromOptions(options);

    expect(bindings.buttonFor(LogicalKeyboardKey.keyW), Btn.up);
    expect(bindings.buttonFor(LogicalKeyboardKey.arrowDown), Btn.down);
    expect(bindings.buttonFor(LogicalKeyboardKey.keyZ), Btn.a);
    expect(bindings.buttonFor(LogicalKeyboardKey.keyQ), isNull);

    bindings.bind(Btn.up, LogicalKeyboardKey.keyQ);
    expect(bindings.buttonFor(LogicalKeyboardKey.keyQ), Btn.up);
    expect(bindings.buttonFor(LogicalKeyboardKey.keyW), isNull);
    expect(bindings.toJson(), {'up': LogicalKeyboardKey.keyQ.keyId});

    options['keyBindings'] = bindings.toJson();
    final restored = KeyBindings.fromOptions(options);
    expect(restored.buttonFor(LogicalKeyboardKey.keyQ), Btn.up);
    expect(restored.buttonFor(LogicalKeyboardKey.keyW), isNull);

    restored.reset();
    expect(restored.buttonFor(LogicalKeyboardKey.keyW), Btn.up);
    expect(restored.buttonFor(LogicalKeyboardKey.keyQ), isNull);
    expect(restored.toJson(), isEmpty);
  });

  test('rótulos de teclas são legíveis', () {
    expect(KeyBindings.labelForId(LogicalKeyboardKey.keyQ.keyId), 'Q');
    expect(KeyBindings.labelForId(LogicalKeyboardKey.escape.keyId), 'ESC');
    expect(KeyBindings.labelForId(LogicalKeyboardKey.space.keyId), 'ESPAÇO');
    expect(KeyBindings.labelForId(LogicalKeyboardKey.arrowUp.keyId), 'CIMA');
    expect(KeyBindings.labelForId(999999), '?');
  });

  test('sensibilidade do D-Pad normaliza e altera os tempos', () {
    expect(normalizeDpadSensitivity(null), dpadNormal);
    expect(normalizeDpadSensitivity('invalido'), dpadNormal);
    expect(nextDpadSensitivity(dpadNormal, 1), dpadFast);
    expect(nextDpadSensitivity(dpadSlow, -1), dpadFast);
    expect(dpadSensitivityLabel(dpadSlow), 'LENTO');
    expect(dpadSensitivityLabel(dpadFast), 'RÁPIDO');
    expect(dpadRepeatTiming(dpadSlow), (480, 150));
    expect(dpadRepeatTiming(dpadNormal), (350, 100));
    expect(dpadRepeatTiming(dpadFast), (220, 60));
  });

  test('controlador aplica a sensibilidade no InputRouter', () {
    final c = GameController();
    expect(c.dpadSensitivity, dpadNormal);
    expect(c.input.repeatDelay, const Duration(milliseconds: 350));

    c.cycleDpadSensitivity(1);
    expect(c.dpadSensitivity, dpadFast);
    expect(c.input.repeatDelay, const Duration(milliseconds: 220));
    expect(c.input.repeatInterval, const Duration(milliseconds: 60));

    c.cycleDpadSensitivity(-1);
    expect(c.dpadSensitivity, dpadNormal);
    expect(c.input.repeatDelay, const Duration(milliseconds: 350));
  });

  testWidgets('InputRouter repete direções enquanto o D-Pad está segurado',
      (tester) async {
    final router = InputRouter()
      ..repeatDelay = const Duration(milliseconds: 100)
      ..repeatInterval = const Duration(milliseconds: 50);
    final seen = <Btn>[];
    router.push(seen.add);

    router.down(Btn.down);
    expect(seen, [Btn.down]);

    await tester.pump(const Duration(milliseconds: 99));
    expect(seen, [Btn.down]);

    await tester.pump(const Duration(milliseconds: 2));
    expect(seen, [Btn.down, Btn.down]);

    await tester.pump(const Duration(milliseconds: 51));
    expect(seen, [Btn.down, Btn.down, Btn.down]);

    router.up(Btn.down);
    await tester.pump(const Duration(milliseconds: 200));
    expect(seen, [Btn.down, Btn.down, Btn.down]);

    router.down(Btn.right);
    router.reset();
    await tester.pump(const Duration(milliseconds: 200));
    expect(seen.last, Btn.right);
    expect(seen.length, 4);
  });
}
