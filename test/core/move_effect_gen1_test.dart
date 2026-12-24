import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/core/move_effect_gen1.dart';
import 'package:gpmon/core/rng.dart';
import 'package:gpmon/core/status_gen1.dart';

void main() {
  group('chances do pokered', () {
    test('efeitos secundários usam percent + 1', () {
      expect(percentPlusOneThreshold(20), 52);
      expect(percentPlusOneThreshold(40), 103);
      expect(percentPlusOneThreshold(10), 26);
      expect(percentPlusOneThreshold(30), 77);
      expect(percentPlusOneThreshold(33), 85);
      expect(MoveEffectGen1.statDownMoveMissThreshold, 64);
    });

    test('confusão secundária usa percent sem + 1', () {
      expect(percentToThreshold(10), 25);
    });

    test('rollChance respeita o limite', () {
      expect(MoveEffectGen1.rollChance(52, FixedGameRng([51])), isTrue);
      expect(MoveEffectGen1.rollChance(52, FixedGameRng([52])), isFalse);
      expect(MoveEffectGen1.rollChance(0, FixedGameRng([])), isTrue);
    });
  });

  group('status por efeito', () {
    test('mapeia todos os efeitos de status', () {
      final poison = MoveEffectGen1.statusChance('POISON_SIDE_EFFECT1')!;
      expect(poison.condition, StatusCondition.poison);
      expect(poison.dedicated, isFalse);
      expect(poison.sideEffect, isTrue);
      expect(poison.threshold, 52);

      final burn = MoveEffectGen1.statusChance('BURN_SIDE_EFFECT2')!;
      expect(burn.condition, StatusCondition.burn);
      expect(burn.threshold, 77);

      final freeze = MoveEffectGen1.statusChance('FREEZE_SIDE_EFFECT1')!;
      expect(freeze.condition, StatusCondition.freeze);
      expect(freeze.threshold, 26);

      final paralysis = MoveEffectGen1.statusChance('PARALYZE_SIDE_EFFECT2')!;
      expect(paralysis.condition, StatusCondition.paralysis);
      expect(paralysis.threshold, 77);

      final sleep = MoveEffectGen1.statusChance('SLEEP_EFFECT')!;
      expect(sleep.condition, StatusCondition.sleep);
      expect(sleep.dedicated, isTrue);
      expect(sleep.threshold, 0);

      expect(
        MoveEffectGen1.statusChance('POISON_EFFECT')!.condition,
        StatusCondition.poison,
      );
      expect(
        MoveEffectGen1.statusChance('PARALYZE_EFFECT')!.condition,
        StatusCondition.paralysis,
      );
      expect(MoveEffectGen1.statusChance('NO_ADDITIONAL_EFFECT'), isNull);
    });

    test('Toxic é o único veneno mau', () {
      expect(MoveEffectGen1.isToxicMove('TOXIC'), isTrue);
      expect(MoveEffectGen1.isToxicMove('POISON_GAS'), isFalse);
      expect(MoveEffectGen1.isToxicMove('POISONPOWDER'), isFalse);
    });
  });

  group('flinch e confusão', () {
    test('flinch 10%/30%', () {
      expect(MoveEffectGen1.flinchThreshold('FLINCH_SIDE_EFFECT1'), 26);
      expect(MoveEffectGen1.flinchThreshold('FLINCH_SIDE_EFFECT2'), 77);
      expect(MoveEffectGen1.flinchThreshold('NO_ADDITIONAL_EFFECT'), isNull);
    });

    test('confusão garantida e secundária', () {
      expect(MoveEffectGen1.confusionThreshold('CONFUSION_EFFECT'), 0);
      expect(
        MoveEffectGen1.confusionThreshold('CONFUSION_SIDE_EFFECT'),
        25,
      );
      expect(MoveEffectGen1.confusionThreshold('POUND'), isNull);
    });
  });

  group('mudanças de stat', () {
    test('up 2 no próprio ataque', () {
      final change = MoveEffectGen1.statChange('ATTACK_UP2_EFFECT')!;
      expect(change.stat, BattleStat.attack);
      expect(change.stages, 2);
      expect(change.targetsSelf, isTrue);
      expect(change.sideEffect, isFalse);
      expect(change.threshold, 0);
    });

    test('down secundário de velocidade', () {
      final change = MoveEffectGen1.statChange('SPEED_DOWN_SIDE_EFFECT')!;
      expect(change.stat, BattleStat.speed);
      expect(change.stages, -1);
      expect(change.targetsSelf, isFalse);
      expect(change.sideEffect, isTrue);
      expect(change.threshold, 85);
    });

    test('down 2 de evasão e down 1 de precisão', () {
      final evasion = MoveEffectGen1.statChange('EVASION_DOWN2_EFFECT')!;
      expect(evasion.stat, BattleStat.evasion);
      expect(evasion.stages, -2);
      expect(evasion.sideEffect, isFalse);

      final accuracy = MoveEffectGen1.statChange('ACCURACY_DOWN1_EFFECT')!;
      expect(accuracy.stat, BattleStat.accuracy);
      expect(accuracy.stages, -1);
    });

    test('todos os ups têm alvo próprio', () {
      for (final effect in [
        'DEFENSE_UP1_EFFECT',
        'SPEED_UP1_EFFECT',
        'SPECIAL_UP1_EFFECT',
        'ACCURACY_UP1_EFFECT',
        'EVASION_UP1_EFFECT',
        'DEFENSE_UP2_EFFECT',
        'SPEED_UP2_EFFECT',
        'SPECIAL_UP2_EFFECT',
        'ACCURACY_UP2_EFFECT',
        'EVASION_UP2_EFFECT',
      ]) {
        final change = MoveEffectGen1.statChange(effect)!;
        expect(change.targetsSelf, isTrue, reason: effect);
        expect(change.stages, greaterThan(0), reason: effect);
      }
    });

    test('efeito sem stat retorna null', () {
      expect(MoveEffectGen1.statChange('POUND'), isNull);
    });
  });

  group('multi-hit', () {
    test('Twineedle e Double Kick dão 2 golpes sem RNG', () {
      expect(MoveEffectGen1.multiHitCount('TWINEEDLE_EFFECT', FixedGameRng([])),
          2);
      expect(
          MoveEffectGen1.multiHitCount('ATTACK_TWICE_EFFECT', FixedGameRng([])),
          2);
    });

    test('2–5 golpes segue a distribuição 3/8,3/8,1/8,1/8', () {
      expect(
        MoveEffectGen1.multiHitCount(
            'TWO_TO_FIVE_ATTACKS_EFFECT', FixedGameRng([0])),
        2,
      );
      expect(
        MoveEffectGen1.multiHitCount(
            'TWO_TO_FIVE_ATTACKS_EFFECT', FixedGameRng([1])),
        3,
      );
      expect(
        MoveEffectGen1.multiHitCount(
            'TWO_TO_FIVE_ATTACKS_EFFECT', FixedGameRng([2, 0])),
        2,
      );
      expect(
        MoveEffectGen1.multiHitCount(
            'TWO_TO_FIVE_ATTACKS_EFFECT', FixedGameRng([2, 1])),
        3,
      );
      expect(
        MoveEffectGen1.multiHitCount(
            'TWO_TO_FIVE_ATTACKS_EFFECT', FixedGameRng([2, 3])),
        5,
      );
    });

    test('não multi-hit retorna null', () {
      expect(MoveEffectGen1.multiHitCount('POUND', FixedGameRng([])), isNull);
    });
  });

  group('dano fixo', () {
    int? damage({
      required String move,
      required String effect,
      int level = 50,
      int defenderHp = 100,
      GameRng? rng,
    }) =>
        FixedDamageGen1.damage(
          moveKey: move,
          effect: effect,
          attackerLevel: level,
          defenderHp: defenderHp,
          rng: rng ?? FixedGameRng([]),
        );

    test('Sonic Boom 20 e Dragon Rage 40', () {
      expect(
        damage(move: 'SONICBOOM', effect: 'SPECIAL_DAMAGE_EFFECT'),
        20,
      );
      expect(
        damage(move: 'DRAGON_RAGE', effect: 'SPECIAL_DAMAGE_EFFECT'),
        40,
      );
    });

    test('Seismic Toss e Night Shade usam o nível', () {
      for (final move in ['SEISMIC_TOSS', 'NIGHT_SHADE']) {
        expect(
          damage(move: move, effect: 'SPECIAL_DAMAGE_EFFECT', level: 73),
          73,
        );
      }
    });

    test('Super Fang dá metade do HP, mínimo 1', () {
      expect(
        damage(
            move: 'SUPER_FANG', effect: 'SUPER_FANG_EFFECT', defenderHp: 101),
        50,
      );
      expect(
        damage(move: 'SUPER_FANG', effect: 'SUPER_FANG_EFFECT', defenderHp: 1),
        1,
      );
      expect(
        damage(move: 'SUPER_FANG', effect: 'SUPER_FANG_EFFECT', defenderHp: 0),
        1,
      );
    });

    test('Psywave sorteia em [1, nível*1.5)', () {
      expect(
        damage(
          move: 'PSYWAVE',
          effect: 'SPECIAL_DAMAGE_EFFECT',
          level: 100,
          rng: FixedGameRng([0, 200, 120]),
        ),
        120,
      );
      expect(
        damage(
          move: 'PSYWAVE',
          effect: 'SPECIAL_DAMAGE_EFFECT',
          level: 100,
          rng: FixedGameRng([0, 149]),
        ),
        149,
      );
      expect(
        damage(
          move: 'PSYWAVE',
          effect: 'SPECIAL_DAMAGE_EFFECT',
          level: 1,
        ),
        1,
      );
    });

    test('efeito que não é de dano fixo retorna null', () {
      expect(damage(move: 'POUND', effect: 'NO_ADDITIONAL_EFFECT'), isNull);
    });
  });

  group('recuo, dreno e cura', () {
    test('recuo é 1/4; Struggle é 1/2; mínimo 1', () {
      expect(RecoilGen1.damage(moveKey: 'TAKE_DOWN', damageDealt: 100), 25);
      expect(RecoilGen1.damage(moveKey: 'DOUBLE_EDGE', damageDealt: 100), 25);
      expect(RecoilGen1.damage(moveKey: 'STRUGGLE', damageDealt: 100), 50);
      expect(RecoilGen1.damage(moveKey: 'TAKE_DOWN', damageDealt: 1), 1);
      expect(RecoilGen1.damage(moveKey: 'TAKE_DOWN', damageDealt: 0), 1);
    });

    test('Jump Kick que erra causa 1 (bug Gen 1)', () {
      expect(RecoilGen1.jumpKickCrashDamage, 1);
    });

    test('dreno cura metade, mínimo 1', () {
      expect(DrainGen1.heal(100), 50);
      expect(DrainGen1.heal(1), 1);
      expect(DrainGen1.heal(0), 1);
    });

    test('Recover/Softboiled curam metade, Rest cura tudo', () {
      expect(
        HealGen1.amount(moveKey: 'RECOVER', maxHp: 160, currentHp: 40),
        80,
      );
      expect(
        HealGen1.amount(moveKey: 'SOFTBOILED', maxHp: 160, currentHp: 100),
        60,
      );
      expect(
        HealGen1.amount(moveKey: 'REST', maxHp: 160, currentHp: 100),
        60,
      );
      expect(
        HealGen1.amount(moveKey: 'RECOVER', maxHp: 160, currentHp: 160),
        0,
      );
      expect(HealGen1.restSleepTurns, 2);
    });
  });

  group('OHKO e flags', () {
    test('OHKO exige velocidade >=', () {
      expect(
        OhkoGen1.succeeds(attackerSpeed: 100, defenderSpeed: 100),
        isTrue,
      );
      expect(
        OhkoGen1.succeeds(attackerSpeed: 101, defenderSpeed: 100),
        isTrue,
      );
      expect(
        OhkoGen1.succeeds(attackerSpeed: 99, defenderSpeed: 100),
        isFalse,
      );
    });

    test('flags de efeito', () {
      expect(MoveEffectFlags.selfFaints('EXPLODE_EFFECT'), isTrue);
      expect(MoveEffectFlags.needsRecharge('HYPER_BEAM_EFFECT'), isTrue);
      expect(MoveEffectFlags.neverMisses('SWIFT_EFFECT'), isTrue);
      expect(MoveEffectFlags.doesNothing('SPLASH_EFFECT'), isTrue);
      expect(
        MoveEffectFlags.noAdditionalEffect('NO_ADDITIONAL_EFFECT'),
        isTrue,
      );
      expect(MoveEffectFlags.payDayMoney(7), 14);
    });
  });

  group('cobertura dos dados reais', () {
    test('todo efeito de moves.json é implementado ou adiado', () {
      final json = jsonDecode(
        File('assets/data/gen1/moves.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final moves = json['moves'] as List<dynamic>;
      final effects = moves
          .map((m) => (m as Map<String, dynamic>)['effect'] as String)
          .toSet();

      final unknown =
          effects.difference(implementedEffects).difference(deferredEffects);
      expect(unknown, isEmpty, reason: 'efeitos sem classificação: $unknown');

      final overlap = implementedEffects.intersection(deferredEffects);
      expect(overlap, isEmpty, reason: 'efeitos duplicados: $overlap');
    });
  });
}
