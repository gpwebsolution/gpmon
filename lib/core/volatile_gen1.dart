/// Efeitos voláteis de batalha da Gen 1 — camada de regra pura.
///
/// Cobre a matemática dos efeitos que dependem do estado do campo e que por
/// isso ficam fora de `move_effect_gen1.dart`:
///
/// - **Reflect / Light Screen** duram até a troca e cortam o dano pela metade.
/// - **Leech Seed** drena 1/8 do HP máximo por turno (mínimo 1).
/// - **Substitute** custa 1/4 do HP máximo e só pode ser usado acima disso.
/// - **Focus Energy** tem o bug B-02: divide o crítico por 4.
/// - **Disable** dura de 1 a 7 turnos.
///
/// Referências: `engine/battle/core.asm`, `engine/battle/effects.asm` e
/// `docs/BUGS_ORIGINAIS.md`.
library;

import 'dart:math';

/// Estado volátil puro que o motor de batalha mantém por lado.
// Agrupa cálculos de efeitos temporários que duram só na batalha.
class VolatileGen1 {
  const VolatileGen1._();

  /// Fração do HP máximo drenada pelo Leech Seed (1/8), mínimo 1.
  static int leechSeedDamage(int maxHp) => max(1, maxHp ~/ 8);

  /// Custo do Substitute em HP (1/4 do máximo, mínimo 1).
  static int substituteCost(int maxHp) => max(1, maxHp ~/ 4);

  /// Substitute só funciona com mais de 1/4 do HP máximo.
  static bool canSubstitute({required int hp, required int maxHp}) =>
      hp > maxHp ~/ 4;

  /// Reflexo/Tela de Luz cortam o dano pela metade (mínimo 1).
  static int screenDamage(int damage) {
    if (damage <= 1) return damage;
    // Metade arredondada para baixo, mas nunca menor que 1.
    final half = damage ~/ 2;
    return half < 1 ? 1 : half;
  }

  /// Bug B-02: Focus Energy divide o limiar de crítico por 4.
  static int focusEnergyCritThreshold(int threshold) => threshold ~/ 4;

  /// Turnos de Disable: 1 a 7.
  static int disableTurns(int roll) => 1 + roll % 7;

  /// Duração de Wrap/Bind/Fire Spin/Clamp na Gen 1 (2–5 turnos).
  ///
  /// Distribuição do Red: 37,5% para 2, 37,5% para 3, 12,5% para 4 e 12,5%
  /// para 5. O [roll] é um valor de 0 a 7.
  static int trapTurns(int roll) {
    // Oito resultados possíveis seguem a distribuição do Red.
    switch (roll % 8) {
      case 0:
      case 1:
      case 2:
        return 2;
      case 3:
      case 4:
      case 5:
        return 3;
      case 6:
        return 4;
      default:
        return 5;
    }
  }

  /// Sorteia um índice de golpe utilizável para o Disable.
  ///
  /// Ignora golpes sem PP e o golpe já desabilitado; devolve `null` se não
  /// houver candidato (o golpe falha).
  static int? pickDisableTarget({
    required List<bool> usable,
    required int roll,
  }) {
    // Monta a lista apenas com golpes utilizáveis (com PP).
    final candidates = <int>[
      for (var i = 0; i < usable.length; i++)
        if (usable[i]) i,
    ];
    if (candidates.isEmpty) return null;
    // Escolhe um candidato usando o sorteio informado.
    return candidates[roll % candidates.length];
  }
}
