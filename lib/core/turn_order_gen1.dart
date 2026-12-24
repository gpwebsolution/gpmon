/// Ordem de turno da Gen 1.
///
/// Fonte: `engine/battle/core.asm` (`.compareSpeed` e
/// `QuarterSpeedDueToParalysis`) e `engine/battle/effects.asm`.
///
/// A Gen 1 não tem uma tabela de prioridade: só dois golpes são especiais —
/// **Quick Attack** sempre age antes e **Counter** sempre age depois. Os
/// demais vão pela Velocidade efetiva (já com estágios aplicados pelo
/// chamador). Paralisia reduz a Velocidade para `>>2` (mínimo 1). Empate é
/// decidido por `BattleRandom < 50 percent + 1` (128/256).
library;

import 'rng.dart';

enum TurnOrder { playerFirst, enemyFirst }

// Decide quem age primeiro em cada turno da Gen 1.
class TurnOrderGen1 {
  const TurnOrderGen1._();

  // Paralisia reduz a Velocidade para um quarto (mínimo 1).
  static int effectiveSpeed(int speed, {required bool paralyzed}) {
    if (!paralyzed) return speed;
    final quartered = speed >> 2;
    return quartered < 1 ? 1 : quartered;
  }

  // Prioridades especiais primeiro, depois velocidade e sorteio no empate.
  static TurnOrder decide({
    required int playerSpeed,
    required int enemySpeed,
    required bool playerParalyzed,
    required bool enemyParalyzed,
    required bool playerQuickAttack,
    required bool enemyQuickAttack,
    required bool playerCounter,
    required bool enemyCounter,
    required GameRng rng,
  }) {
    // Quick Attack sempre age antes do golpe normal do oponente.
    if (playerQuickAttack != enemyQuickAttack) {
      return playerQuickAttack ? TurnOrder.playerFirst : TurnOrder.enemyFirst;
    }
    // Counter sempre age depois do golpe normal do oponente.
    if (playerCounter != enemyCounter) {
      return playerCounter ? TurnOrder.enemyFirst : TurnOrder.playerFirst;
    }

    final player = effectiveSpeed(playerSpeed, paralyzed: playerParalyzed);
    final enemy = effectiveSpeed(enemySpeed, paralyzed: enemyParalyzed);
    // Sem prioridade, quem tiver maior Velocidade efetiva age primeiro.
    if (player != enemy) {
      return player > enemy ? TurnOrder.playerFirst : TurnOrder.enemyFirst;
    }

    // Empate é decidido por moeda eletrônica: 128 de 256.
    return rng.nextInt(256) < 128
        ? TurnOrder.playerFirst
        : TurnOrder.enemyFirst;
  }
}
