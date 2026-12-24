import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/world/map_models.dart';
import 'package:gpmon/game/world/tile_animation.dart';
import 'package:gpmon/game/world/walk_animation.dart';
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
    expect(WorldHealSequence.activeBalls(0), 1);
    expect(WorldHealSequence.activeBalls(3), 3);
    expect(WorldHealSequence.activeBalls(9), 6);
    expect(WorldHealSequence.litBalls(0, 3), 0);
    expect(WorldHealSequence.litBalls(23 / 60, 3), 0);
    expect(WorldHealSequence.litBalls(24 / 60, 3), 1);
    expect(WorldHealSequence.litBalls(48 / 60, 3), 2);
    expect(WorldHealSequence.litBalls(72 / 60, 3), 3);
    expect(WorldHealSequence.flashing(72 / 60, 3), isTrue);
    expect(WorldHealSequence.litBalls(100 / 60, 3), 3);
    final total = WorldHealSequence.totalSecondsFor(3);
    expect(WorldHealSequence.litBalls(total, 3), 3);
    expect(WorldHealSequence.flashing(total, 3), isFalse);
    expect(total, greaterThan(1.0));
  });

  group('tiles animados do overworld', () {
    test('ciclo de 21 frames a 60 FPS', () {
      expect(movingBgTick(0), 0);
      expect(movingBgTick(20 / 60), 0);
      expect(movingBgTick(21 / 60), 1);
      expect(movingBgTick(42 / 60), 2);
    });

    test('água percorre rotação direita/esquerda do Red', () {
      expect([for (var i = 0; i < 8; i++) waterAnimFrame(i * 21 / 60)],
          [0, 1, 2, 3, 2, 1, 0, 3]);
      expect(waterAnimFrame(8 * 21 / 60), 0);
    });

    test('flor usa [0, 0, 1, 2] a cada 21 frames', () {
      expect([for (var i = 0; i < 4; i++) flowerAnimFrame(i * 21 / 60)],
          [0, 0, 1, 2]);
      expect(flowerAnimFrame(4 * 21 / 60), 0);
    });
  });

  group('animação de caminhada do overworld', () {
    test('durações do Red: jogador 16, bicicleta 8 e NPC 32 frames', () {
      expect(walkStepFrames, 16);
      expect(bikeStepFrames, 8);
      expect(npcStepFrames, 32);
      expect(walkPhaseFrames, 8);
    });

    test('fases trocam a cada 8 frames a 60 FPS', () {
      expect(walkPhaseAt(0), 0);
      expect(walkPhaseAt(8 / 60 - 0.001), 0);
      expect(walkPhaseAt(8 / 60), 1);
      expect(walkPhaseAt(16 / 60), 2);
      expect(walkPhaseAt(24 / 60), 3);
      expect(walkPhaseAt(32 / 60), 0);
    });

    test('jogador alterna parado/passo e espelha o pé em cima/baixo', () {
      final down = [
        for (var p = 0; p < 4; p++) walkAnimationFrame(Dir.down, p)
      ];
      expect(down.map((pose) => pose.frame), [0, 3, 0, 3]);
      expect(down.map((pose) => pose.mirror), [false, false, false, true]);

      final up = [for (var p = 0; p < 4; p++) walkAnimationFrame(Dir.up, p)];
      expect(up.map((pose) => pose.frame), [1, 4, 1, 4]);
      expect(up.map((pose) => pose.mirror), [false, false, false, true]);

      final left = [
        for (var p = 0; p < 4; p++) walkAnimationFrame(Dir.left, p)
      ];
      expect(left.map((pose) => pose.frame), [2, 5, 2, 5]);
      expect(left.every((pose) => !pose.mirror), isTrue);

      final right = [
        for (var p = 0; p < 4; p++) walkAnimationFrame(Dir.right, p)
      ];
      expect(right.map((pose) => pose.frame), [2, 5, 2, 5]);
      expect(right.every((pose) => pose.mirror), isTrue);
    });

    test('NPC usa as 8 poses da folha e espelha o passo em cima/baixo', () {
      final down = [
        for (var p = 0; p < 4; p++)
          walkAnimationFrame(Dir.down, p, kind: WalkSheetKind.npc)
      ];
      expect(down.map((pose) => pose.frame), [0, 1, 0, 1]);

      final up = [
        for (var p = 0; p < 4; p++)
          walkAnimationFrame(Dir.up, p, kind: WalkSheetKind.npc)
      ];
      expect(up.map((pose) => pose.frame), [2, 3, 2, 3]);
      expect(up.map((pose) => pose.mirror), [false, false, false, true]);

      final left = [
        for (var p = 0; p < 4; p++)
          walkAnimationFrame(Dir.left, p, kind: WalkSheetKind.npc)
      ];
      expect(left.map((pose) => pose.frame), [4, 5, 4, 5]);

      final right = [
        for (var p = 0; p < 4; p++)
          walkAnimationFrame(Dir.right, p, kind: WalkSheetKind.npc)
      ];
      expect(right.map((pose) => pose.frame), [6, 7, 6, 7]);
      expect(right.every((pose) => !pose.mirror), isTrue);
    });
  });
}
