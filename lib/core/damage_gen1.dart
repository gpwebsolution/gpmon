/// Dano da Gen 1.
///
/// Fonte: `engine/battle/core.asm` (DamageCalculation, RandomizeDamage) e
/// `constants/battle_constants.asm` (limites e fatores de tipo).
library;

import 'rng.dart';
import 'stat_stages.dart';
import 'type_chart.dart';

class DamageResult {
  const DamageResult({
    required this.damage,
    required this.critical,
    required this.stab,
    required this.immunityMiss,
    required this.typeFactorScaled,
  });

  final int damage;
  final bool critical;
  final bool stab;

  /// `true` quando a efetividade de tipo zerou o dano (o golpe "erra").
  final bool immunityMiss;

  /// Produto dos fatores de tipo (escala 10), para mensagens/IA.
  final int typeFactorScaled;
}

class DamageGen1 {
  const DamageGen1._();

  static const int minNeutralDamage = 2;
  static const int maxNeutralDamage = 999;

  /// Limiar de crítico: `floor(velBase / 2)`, ×8 em golpes de alto crítico,
  /// com teto 255. Sorteia `rnd(0..255) < limiar`.
  static bool isCritical({
    required int baseSpeed,
    required bool highCritMove,
    required GameRng rng,
  }) {
    var threshold = baseSpeed ~/ 2;
    if (highCritMove) threshold *= 8;
    if (threshold > 255) threshold = 255;
    return rng.nextInt(256) < threshold;
  }

  /// Calcula o dano (sem efeitos de golpe como dano fixo).
  static DamageResult calculate({
    required int level,
    required int power,
    required int attack,
    required int defense,
    required PokemonType moveType,
    required List<PokemonType> attackerTypes,
    required List<PokemonType> defenderTypes,
    required GameRng rng,
    bool critical = false,
    bool burned = false,
    int attackerAttackStage = 0,
    int defenderDefenseStage = 0,
  }) {
    final effectiveLevel = critical ? level * 2 : level;

    var atk = attack;
    var def = defense;
    if (!critical) {
      atk = StatStages.apply(atk, attackerAttackStage);
      def = StatStages.apply(def, defenderDefenseStage);
      if (burned && TypeChart.isPhysical(moveType)) {
        atk = atk ~/ 2;
      }
    }
    if (def <= 0) def = 1;

    var damage = (2 * effectiveLevel ~/ 5) + 2;
    damage = damage * power;
    damage = damage * atk;
    damage = damage ~/ def;
    damage = damage ~/ 50;
    damage += 2;
    damage = damage.clamp(minNeutralDamage, maxNeutralDamage);

    final stab = attackerTypes.contains(moveType);
    if (stab) damage = damage + damage ~/ 2;

    var typeFactor = TypeChart.neutral;
    for (final defenderType in defenderTypes) {
      final factor = TypeChart.factorOf(moveType, defenderType);
      typeFactor = (typeFactor * factor) ~/ TypeChart.neutral;
      damage = (damage * factor) ~/ 10;
    }

    if (damage == 0) {
      return DamageResult(
        damage: 0,
        critical: critical,
        stab: stab,
        immunityMiss: true,
        typeFactorScaled: typeFactor,
      );
    }

    if (damage >= 2) {
      final roll = 217 + rng.nextInt(39);
      damage = damage * roll ~/ 255;
      if (damage < 1) damage = 1;
    }

    return DamageResult(
      damage: damage,
      critical: critical,
      stab: stab,
      immunityMiss: false,
      typeFactorScaled: typeFactor,
    );
  }
}
