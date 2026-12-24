import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/ui/battle/battle_layout.dart';

void main() {
  const heights = <double>[144, 160, 192, 224];

  bool insideArena(BattleLayout l, Rect r) =>
      r.left >= -0.01 &&
      r.top >= -0.01 &&
      r.right <= l.width + 0.01 &&
      r.bottom <= l.arenaHeight + 0.01;

  test('quadro lógico começa em 160×144 e cresce com a área', () {
    expect(BattleLayout.forSize(540, 780).height, closeTo(231.11, 0.2));
    expect(BattleLayout.forSize(873, 393).height, 144);
    expect(BattleLayout.forSize(873, 393).width, closeTo(319.78, 0.2));
    final tall = BattleLayout.forSize(393, 524);
    expect(tall.height, closeTo(213.4, 0.2));
    expect(tall.height, greaterThanOrEqualTo(144));
    expect(tall.bottomHeight, 46);
    expect(tall.arenaHeight, closeTo(tall.height - 46, 0.001));
  });

  test('quadro preenche a área física sem tarjas', () {
    for (final size in const [
      [540.0, 780.0],
      [393.0, 524.0],
      [873.0, 393.0],
      [360.0, 800.0],
      [1280.0, 720.0],
    ]) {
      final l = BattleLayout.forSize(size[0], size[1]);
      expect(l.width * l.scale, closeTo(size[0], 0.01));
      expect(l.height * l.scale, closeTo(size[1], 0.01));
    }
  });

  for (final h in heights) {
    test('H=$h: sprites e HUD dentro da arena e fora da área inferior', () {
      final l = BattleLayout.forSize(160, h);
      expect(l.height, h);
      expect(l.arenaHeight, h - 46);

      expect(insideArena(l, l.enemySpriteRect), isTrue,
          reason: 'sprite inimigo em H=$h');
      expect(insideArena(l, l.playerSpriteRect), isTrue,
          reason: 'sprite jogador em H=$h');
      expect(insideArena(l, l.enemyInfoRect), isTrue,
          reason: 'HP inimigo em H=$h');
      expect(insideArena(l, l.playerInfoRect), isTrue,
          reason: 'HP jogador em H=$h');

      // Nada do HUD/sprites invade a faixa do menu/diálogo.
      for (final r in [
        l.enemySpriteRect,
        l.playerSpriteRect,
        l.enemyInfoRect,
        l.playerInfoRect,
      ]) {
        expect(r.bottom, lessThanOrEqualTo(l.bottomTop + 0.01));
      }

      // Caixas de HP não se sobrepõem.
      expect(l.enemyInfoRect.overlaps(l.playerInfoRect), isFalse);
      expect(l.enemyInfoRect.overlaps(l.playerSpriteRect), isFalse);
      expect(l.playerInfoRect.overlaps(l.playerSpriteRect), isFalse);
    });
  }

  test('sprites da arena usam o tamanho nativo do Red (56 e 64)', () {
    expect(BattleLayout.enemySpriteSize, 56);
    expect(BattleLayout.playerSpriteSize, 64);
    final l = BattleLayout.forSize(160, 144);
    expect(l.enemySpriteRect.width, 56);
    expect(l.enemySpriteRect.height, 56);
    expect(l.playerSpriteRect.width, 64);
    expect(l.playerSpriteRect.height, 64);
  });

  test('inimigo no topo-direito e jogador no baixo-esquerdo da arena', () {
    for (final h in heights) {
      final l = BattleLayout.forSize(160, h);
      expect(l.enemyCenter.dx, greaterThan(l.width / 2));
      expect(l.enemyCenter.dy, lessThan(l.arenaHeight / 2));
      expect(l.playerCenter.dx, lessThan(l.width / 2));
      expect(l.playerCenter.dy, greaterThan(l.arenaHeight / 2));
      expect(l.centerOf(true), l.playerCenter);
      expect(l.centerOf(false), l.enemyCenter);
    }
  });
}
