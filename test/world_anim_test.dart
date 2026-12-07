import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/world_game.dart';

void main() {
  test('água vira costa quando encosta em terra', () {
    expect(waterAnimFor(nearLand: false), 'world_water');
    expect(waterAnimFor(nearLand: true), 'world_coast');
  });

  test('luz da torre fica no canto superior esquerdo do telhado', () {
    expect(towerLightAt(tile: 6, above: 2, left: 2), isTrue);
    expect(towerLightAt(tile: 6, above: 6, left: 2), isFalse);
    expect(towerLightAt(tile: 6, above: 2, left: 6), isFalse);
    expect(towerLightAt(tile: 5, above: 2, left: 2), isFalse);
    expect(towerLightAt(tile: 6, above: -1, left: -1), isTrue);
  });

  test('PC ocupa o início da fileira de prateleiras', () {
    expect(pcAt(tile: 14, left: 2), isTrue);
    expect(pcAt(tile: 14, left: 14), isFalse);
    expect(pcAt(tile: 13, left: 2), isFalse);
  });

  test('escada usa o tile dedicado', () {
    expect(stairsAt(tile: stairsTile), isTrue);
    expect(stairsAt(tile: 7), isFalse);
    expect(stairsAt(tile: 15), isFalse);
  });

  test('tela do PC alterna a 2 FPS', () {
    expect(pcScreenOn(0), isFalse);
    expect(pcScreenOn(0.49), isFalse);
    expect(pcScreenOn(0.5), isTrue);
    expect(pcScreenOn(1.0), isFalse);
  });

  test('máquina de cura acende as esferas uma a uma', () {
    expect(WorldHealSequence.balls, 6);
    expect(WorldHealSequence.litBall(0), 0);
    expect(WorldHealSequence.litBall(7 / 60), 0);
    expect(WorldHealSequence.litBall(8 / 60), 1);
    expect(WorldHealSequence.litBall(40 / 60), 5);
    expect(WorldHealSequence.litBall(48 / 60), -1);
    expect(WorldHealSequence.litBall(WorldHealSequence.totalSeconds), -1);
    expect(WorldHealSequence.totalSeconds, greaterThan(0.9));
  });
}
