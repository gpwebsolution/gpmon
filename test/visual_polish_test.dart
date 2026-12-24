import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/world_game.dart';
import 'package:gpmon/ui/gb.dart';

void main() {
  test('Gb.text arredonda tamanhos fracionários para inteiro', () {
    expect(Gb.text(size: 7.5).fontSize, 8);
    expect(Gb.text(size: 8.5).fontSize, 9);
    expect(Gb.text(size: 6.8).fontSize, 7);
    expect(Gb.text(size: 8).fontSize, 8);
  });

  test('worldAnimFrame desincroniza a fase por tile', () {
    int frame(int x, int y, double t) => worldAnimFrame(
          frames: 4,
          fps: 8,
          time: t,
          x: x,
          y: y,
        );

    expect(
      worldAnimFrame(frames: 1, fps: 8, time: 1, x: 3, y: 4),
      0,
      reason: 'animação estática não tem fase',
    );

    final origin = frame(0, 0, 0.5);
    final neighbor = frame(1, 0, 0.5);
    expect(origin, inInclusiveRange(0, 3));
    expect(neighbor, inInclusiveRange(0, 3));
    expect(origin, isNot(neighbor),
        reason: 'tiles vizinhos não devem animar em fase');

    expect(frame(2, 3, 1.25), frame(2, 3, 1.25));
  });
}
