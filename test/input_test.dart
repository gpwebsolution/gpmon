import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/input.dart';

void main() {
  test('START e SELECT não são direções', () {
    expect(Btn.start.isDir, isFalse);
    expect(Btn.select.isDir, isFalse);
    expect(Btn.start.dir, isNull);
    expect(Btn.select.dir, isNull);
    expect(Btn.a.isDir, isFalse);
    expect(Btn.up.isDir, isTrue);
  });

  test('InputRouter entrega START/SELECT ao mundo sem repetição', () {
    final input = InputRouter();
    final pressed = <Btn>[];
    input.onWorldPress = pressed.add;

    input.down(Btn.start);
    input.up(Btn.start);
    input.down(Btn.select);
    input.up(Btn.select);

    expect(pressed, [Btn.start, Btn.select]);
  });

  test('InputRouter prioriza a tela de UI ativa', () {
    final input = InputRouter();
    final world = <Btn>[];
    final ui = <Btn>[];
    input.onWorldPress = world.add;
    input.push(ui.add);

    input.down(Btn.start);

    expect(world, isEmpty);
    expect(ui, [Btn.start]);
  });
}
