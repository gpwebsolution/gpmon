/// Efeitos de golpe da Gen 1 — camada de regra pura.
///
/// Fontes:
/// - `constants/move_effect_constants.asm` (nomes dos efeitos).
/// - `engine/battle/effects.asm` (`StatModifierUpEffect`,
///   `StatModifierDownEffect`, `FlinchSideEffect`, confusão, sono, etc.).
/// - `engine/battle/core.asm` (dano fixo, OHKO, Super Fang, Jump Kick).
/// - `engine/battle/move_effects/` (`drain_hp`, `recoil`, `heal`, `pay_day`).
///
/// Este módulo cobre a **matemática/teste** dos efeitos. Efeitos que dependem
/// de estado de batalha (Reflect, Leech Seed, Transform…) ficam em [deferred]
/// até o motor de turno existir; todos os 165 golpes usam apenas efeitos
/// conhecidos (ver `test/core/move_effect_gen1_test.dart`).
library;

import 'dart:math';

import 'rng.dart';
import 'status_gen1.dart';

enum BattleStat { attack, defense, speed, special, accuracy, evasion }

/// Aproximações do pokered: `P percent` é `P * 255 / 100` (divisão inteira).
// Converte porcentagem para a escala 0..255 usada pelo Red.
int percentToThreshold(int percent) => percent * 255 ~/ 100;

/// O pokered usa `P percent + 1` como limite em `BattleRandom < limite`.
// O jogo soma 1 ao limite antes de comparar (detalhe do asm).
int percentPlusOneThreshold(int percent) => percentToThreshold(percent) + 1;

class StatusChance {
  const StatusChance({
    required this.condition,
    required this.dedicated,
    required this.sideEffect,
    required this.threshold,
  });

  final StatusCondition condition;
  final bool dedicated;
  final bool sideEffect;

  /// 0 = sempre (se o golpe acertar); senão `BattleRandom < threshold`.
  final int threshold;
}

class StatChange {
  const StatChange({
    required this.stat,
    required this.stages,
    required this.targetsSelf,
    required this.sideEffect,
    required this.threshold,
  });

  final BattleStat stat;
  final int stages;
  final bool targetsSelf;
  final bool sideEffect;
  final int threshold;
}

class MoveEffectGen1 {
  const MoveEffectGen1._();

  /// Gen 1: efeitos de queda de stat de golpes comuns têm 25% de "errar".
  // Valor pronto (25% + 1) usado quando o efeito secundário falha.
  static final int statDownMoveMissThreshold = percentPlusOneThreshold(25);

  /// Veneno/queimadura/congelamento/paralisia por efeito secundário.
  // Mapeia cada nome de efeito para condição e chance de aplicar status.
  static StatusChance? statusChance(String effect) {
    switch (effect) {
      case 'POISON_SIDE_EFFECT1':
        return StatusChance(
          condition: StatusCondition.poison,
          dedicated: false,
          sideEffect: true,
          threshold: percentPlusOneThreshold(20),
        );
      case 'POISON_SIDE_EFFECT2':
        return StatusChance(
          condition: StatusCondition.poison,
          dedicated: false,
          sideEffect: true,
          threshold: percentPlusOneThreshold(40),
        );
      case 'BURN_SIDE_EFFECT1':
        return StatusChance(
          condition: StatusCondition.burn,
          dedicated: false,
          sideEffect: true,
          threshold: percentPlusOneThreshold(10),
        );
      case 'BURN_SIDE_EFFECT2':
        return StatusChance(
          condition: StatusCondition.burn,
          dedicated: false,
          sideEffect: true,
          threshold: percentPlusOneThreshold(30),
        );
      case 'FREEZE_SIDE_EFFECT1':
      case 'FREEZE_SIDE_EFFECT2':
        return StatusChance(
          condition: StatusCondition.freeze,
          dedicated: false,
          sideEffect: true,
          threshold: percentPlusOneThreshold(
            effect.endsWith('2') ? 30 : 10,
          ),
        );
      case 'PARALYZE_SIDE_EFFECT1':
        return StatusChance(
          condition: StatusCondition.paralysis,
          dedicated: false,
          sideEffect: true,
          threshold: percentPlusOneThreshold(10),
        );
      case 'PARALYZE_SIDE_EFFECT2':
        return StatusChance(
          condition: StatusCondition.paralysis,
          dedicated: false,
          sideEffect: true,
          threshold: percentPlusOneThreshold(30),
        );
      case 'SLEEP_EFFECT':
        return const StatusChance(
          condition: StatusCondition.sleep,
          dedicated: true,
          sideEffect: false,
          threshold: 0,
        );
      case 'POISON_EFFECT':
        return const StatusChance(
          condition: StatusCondition.poison,
          dedicated: true,
          sideEffect: false,
          threshold: 0,
        );
      case 'PARALYZE_EFFECT':
        return const StatusChance(
          condition: StatusCondition.paralysis,
          dedicated: true,
          sideEffect: false,
          threshold: 0,
        );
      default:
        return null;
    }
  }

  static bool isToxicMove(String moveKey) => moveKey == 'TOXIC';

  /// Flinch por efeito secundário (não existe flinch garantido).
  static int? flinchThreshold(String effect) {
    switch (effect) {
      case 'FLINCH_SIDE_EFFECT1':
        return percentPlusOneThreshold(10);
      case 'FLINCH_SIDE_EFFECT2':
        return percentPlusOneThreshold(30);
      default:
        return null;
    }
  }

  /// Confusão: 0 = sempre; senão `BattleRandom < threshold`.
  static int? confusionThreshold(String effect) {
    switch (effect) {
      case 'CONFUSION_EFFECT':
        return 0;
      case 'CONFUSION_SIDE_EFFECT':
        return percentToThreshold(10);
      default:
        return null;
    }
  }

  static bool rollChance(int threshold, GameRng rng) {
    if (threshold == 0) return true;
    return rng.nextInt(256) < threshold;
  }

  // Traduz efeitos de subir/descer atributo em mudança de estágio.
  static StatChange? statChange(String effect) {
    // Tabelas por direção e quantidade de estágios aplicados.
    const up1 = {
      'ATTACK_UP1_EFFECT': BattleStat.attack,
      'DEFENSE_UP1_EFFECT': BattleStat.defense,
      'SPEED_UP1_EFFECT': BattleStat.speed,
      'SPECIAL_UP1_EFFECT': BattleStat.special,
      'ACCURACY_UP1_EFFECT': BattleStat.accuracy,
      'EVASION_UP1_EFFECT': BattleStat.evasion,
    };
    const up2 = {
      'ATTACK_UP2_EFFECT': BattleStat.attack,
      'DEFENSE_UP2_EFFECT': BattleStat.defense,
      'SPEED_UP2_EFFECT': BattleStat.speed,
      'SPECIAL_UP2_EFFECT': BattleStat.special,
      'ACCURACY_UP2_EFFECT': BattleStat.accuracy,
      'EVASION_UP2_EFFECT': BattleStat.evasion,
    };
    const down1 = {
      'ATTACK_DOWN1_EFFECT': BattleStat.attack,
      'DEFENSE_DOWN1_EFFECT': BattleStat.defense,
      'SPEED_DOWN1_EFFECT': BattleStat.speed,
      'SPECIAL_DOWN1_EFFECT': BattleStat.special,
      'ACCURACY_DOWN1_EFFECT': BattleStat.accuracy,
      'EVASION_DOWN1_EFFECT': BattleStat.evasion,
    };
    const down2 = {
      'ATTACK_DOWN2_EFFECT': BattleStat.attack,
      'DEFENSE_DOWN2_EFFECT': BattleStat.defense,
      'SPEED_DOWN2_EFFECT': BattleStat.speed,
      'SPECIAL_DOWN2_EFFECT': BattleStat.special,
      'ACCURACY_DOWN2_EFFECT': BattleStat.accuracy,
      'EVASION_DOWN2_EFFECT': BattleStat.evasion,
    };
    const side = {
      'ATTACK_DOWN_SIDE_EFFECT': BattleStat.attack,
      'DEFENSE_DOWN_SIDE_EFFECT': BattleStat.defense,
      'SPEED_DOWN_SIDE_EFFECT': BattleStat.speed,
      'SPECIAL_DOWN_SIDE_EFFECT': BattleStat.special,
    };

    if (up1.containsKey(effect) || up2.containsKey(effect)) {
      return StatChange(
        stat: up1[effect] ?? up2[effect]!,
        stages: up1.containsKey(effect) ? 1 : 2,
        targetsSelf: true,
        sideEffect: false,
        threshold: 0,
      );
    }
    if (down1.containsKey(effect) || down2.containsKey(effect)) {
      return StatChange(
        stat: down1[effect] ?? down2[effect]!,
        stages: down1.containsKey(effect) ? -1 : -2,
        targetsSelf: false,
        sideEffect: false,
        threshold: 0,
      );
    }
    if (side.containsKey(effect)) {
      return StatChange(
        stat: side[effect]!,
        stages: -1,
        targetsSelf: false,
        sideEffect: true,
        threshold: percentPlusOneThreshold(33),
      );
    }
    return null;
  }

  /// Número de golpes de um movimento multi-hit; `null` se não for multi-hit.
  static int? multiHitCount(String effect, GameRng rng) {
    // Alguns golpes batem sempre 2 vezes; outros sorteiam de 2 a 5.
    switch (effect) {
      case 'TWINEEDLE_EFFECT':
      case 'ATTACK_TWICE_EFFECT':
        return 2;
      case 'TWO_TO_FIVE_ATTACKS_EFFECT':
      case 'EFFECT_1E':
        final first = rng.nextInt(4);
        if (first < 2) return first + 2;
        return rng.nextInt(4) + 2;
      default:
        return null;
    }
  }
}

/// Dano fixo (Super Fang, Seismic Toss, Night Shade, Sonic Boom, Dragon Rage,
/// Psywave). Retorna `null` quando o efeito não é de dano fixo.
class FixedDamageGen1 {
  const FixedDamageGen1._();

  static int? damage({
    required String moveKey,
    required String effect,
    required int attackerLevel,
    required int defenderHp,
    required GameRng rng,
  }) {
    // Super Fang tira metade do HP atual, com mínimo de 1.
    if (effect == 'SUPER_FANG_EFFECT') {
      final half = defenderHp ~/ 2;
      return half < 1 ? 1 : half;
    }
    if (effect != 'SPECIAL_DAMAGE_EFFECT') return null;
    switch (moveKey) {
      case 'SEISMIC_TOSS':
      case 'NIGHT_SHADE':
        return attackerLevel;
      case 'SONICBOOM':
        return 20;
      case 'DRAGON_RAGE':
        return 40;
      case 'PSYWAVE':
        // Psywave sorteia entre 1 e 1,5x o nível, sem repetir zero.
        final limit = attackerLevel + attackerLevel ~/ 2;
        if (limit <= 1) return 1;
        int roll;
        do {
          roll = rng.nextInt(256);
        } while (roll == 0 || roll >= limit);
        return roll;
      default:
        return null;
    }
  }
}

class RecoilGen1 {
  const RecoilGen1._();

  /// 1/4 do dano; Struggle 1/2; mínimo 1.
  static int damage({required String moveKey, required int damageDealt}) {
    final divisor = moveKey == 'STRUGGLE' ? 2 : 4;
    final value = damageDealt ~/ divisor;
    return value < 1 ? 1 : value;
  }

  /// Gen 1: Jump Kick que erra causa 1 de dano (bug do `wDamage` zerado).
  static const int jumpKickCrashDamage = 1;
}

class DrainGen1 {
  const DrainGen1._();

  /// Absorve metade do dano, mínimo 1.
  static int heal(int damageDealt) {
    final value = damageDealt ~/ 2;
    return value < 1 ? 1 : value;
  }
}

class HealGen1 {
  const HealGen1._();

  /// Rest deixa o usuário com sono por 2 turnos.
  static const int restSleepTurns = 2;

  /// Recover/Softboiled curam metade do HP máximo; Rest cura tudo.
  /// Retorna o HP efetivamente recuperado (respeitando o teto).
  static int amount({
    required String moveKey,
    required int maxHp,
    required int currentHp,
  }) {
    if (currentHp >= maxHp) return 0;
    // Rest cura tudo; os outros golpes de cura curam metade do máximo.
    final raw = moveKey == 'REST' ? maxHp : maxHp ~/ 2;
    final missing = maxHp - currentHp;
    return min(raw, missing);
  }
}

// Golpes de nocaute instantâneo exigem velocidade suficiente na Gen 1.
class OhkoGen1 {
  const OhkoGen1._();

  /// OHKO só funciona se a Velocidade do usuário for >= a do alvo
  /// (a precisão de 30% já é testada antes pelo motor).
  static bool succeeds({
    required int attackerSpeed,
    required int defenderSpeed,
  }) =>
      attackerSpeed >= defenderSpeed;
}

// Sinaliza propriedades simples de efeitos especiais.
class MoveEffectFlags {
  const MoveEffectFlags._();

  static bool selfFaints(String effect) => effect == 'EXPLODE_EFFECT';
  static bool needsRecharge(String effect) => effect == 'HYPER_BEAM_EFFECT';
  static bool neverMisses(String effect) => effect == 'SWIFT_EFFECT';
  static bool doesNothing(String effect) => effect == 'SPLASH_EFFECT';
  static bool noAdditionalEffect(String effect) =>
      effect == 'NO_ADDITIONAL_EFFECT';

  static int payDayMoney(int attackerLevel) => attackerLevel * 2;
}

/// Efeitos cuja matemática/teste já está implementada.
const Set<String> implementedEffects = {
  'NO_ADDITIONAL_EFFECT',
  'POISON_SIDE_EFFECT1',
  'POISON_SIDE_EFFECT2',
  'BURN_SIDE_EFFECT1',
  'BURN_SIDE_EFFECT2',
  'FREEZE_SIDE_EFFECT1',
  'FREEZE_SIDE_EFFECT2',
  'PARALYZE_SIDE_EFFECT1',
  'PARALYZE_SIDE_EFFECT2',
  'SLEEP_EFFECT',
  'POISON_EFFECT',
  'PARALYZE_EFFECT',
  'FLINCH_SIDE_EFFECT1',
  'FLINCH_SIDE_EFFECT2',
  'CONFUSION_SIDE_EFFECT',
  'CONFUSION_EFFECT',
  'ATTACK_UP1_EFFECT',
  'DEFENSE_UP1_EFFECT',
  'SPEED_UP1_EFFECT',
  'SPECIAL_UP1_EFFECT',
  'ACCURACY_UP1_EFFECT',
  'EVASION_UP1_EFFECT',
  'ATTACK_UP2_EFFECT',
  'DEFENSE_UP2_EFFECT',
  'SPEED_UP2_EFFECT',
  'SPECIAL_UP2_EFFECT',
  'ACCURACY_UP2_EFFECT',
  'EVASION_UP2_EFFECT',
  'ATTACK_DOWN1_EFFECT',
  'DEFENSE_DOWN1_EFFECT',
  'SPEED_DOWN1_EFFECT',
  'SPECIAL_DOWN1_EFFECT',
  'ACCURACY_DOWN1_EFFECT',
  'EVASION_DOWN1_EFFECT',
  'ATTACK_DOWN2_EFFECT',
  'DEFENSE_DOWN2_EFFECT',
  'SPEED_DOWN2_EFFECT',
  'SPECIAL_DOWN2_EFFECT',
  'ACCURACY_DOWN2_EFFECT',
  'EVASION_DOWN2_EFFECT',
  'ATTACK_DOWN_SIDE_EFFECT',
  'DEFENSE_DOWN_SIDE_EFFECT',
  'SPEED_DOWN_SIDE_EFFECT',
  'SPECIAL_DOWN_SIDE_EFFECT',
  'TWO_TO_FIVE_ATTACKS_EFFECT',
  'EFFECT_1E',
  'ATTACK_TWICE_EFFECT',
  'TWINEEDLE_EFFECT',
  'SUPER_FANG_EFFECT',
  'SPECIAL_DAMAGE_EFFECT',
  'OHKO_EFFECT',
  'RECOIL_EFFECT',
  'DRAIN_HP_EFFECT',
  'DREAM_EATER_EFFECT',
  'HEAL_EFFECT',
  'PAY_DAY_EFFECT',
  'JUMP_KICK_EFFECT',
  'EXPLODE_EFFECT',
  'HYPER_BEAM_EFFECT',
  'SWIFT_EFFECT',
  'SPLASH_EFFECT',
};

/// Efeitos que exigem estado de batalha e ficam para o motor de turno.
const Set<String> deferredEffects = {
  'BIDE_EFFECT',
  'CHARGE_EFFECT',
  'CONVERSION_EFFECT',
  'DISABLE_EFFECT',
  'FLY_EFFECT',
  'FOCUS_ENERGY_EFFECT',
  'HAZE_EFFECT',
  'LEECH_SEED_EFFECT',
  'LIGHT_SCREEN_EFFECT',
  'METRONOME_EFFECT',
  'MIMIC_EFFECT',
  'MIRROR_MOVE_EFFECT',
  'MIST_EFFECT',
  'RAGE_EFFECT',
  'REFLECT_EFFECT',
  'SUBSTITUTE_EFFECT',
  'SWITCH_AND_TELEPORT_EFFECT',
  'THRASH_PETAL_DANCE_EFFECT',
  'TRANSFORM_EFFECT',
  'TRAPPING_EFFECT',
};
