/// Regras de cálculo de atributos da Gen 1 (D1).
library;

import 'dart:math';

import 'data.dart';
import 'models.dart';

enum RulesetKind { gen1 }

// Na Gen 1, certos tipos usam o atributo Especial.
MoveCategory _gen1CategoryFor(ElementType type) => switch (type) {
      ElementType.fire ||
      ElementType.water ||
      ElementType.grass ||
      ElementType.electric ||
      ElementType.psychic ||
      ElementType.ice ||
      ElementType.dragon =>
        MoveCategory.special,
      _ => MoveCategory.physical,
    };

// Interface com os cálculos de batalha por geração.
abstract class Ruleset {
  const Ruleset();

  RulesetKind get kind;
  int maxHp(Creature c);
  int attack(Creature c);
  int defense(Creature c);
  int specialAttack(Creature c);
  int specialDefense(Creature c);
  int speed(Creature c);

  /// Categoria de dano do golpe (D3).
  MoveCategory categoryOf(Move move);

  /// Sorteia crítico conforme a geração.
  bool rollCrit(Random rng, Creature attacker, Move move);

  /// Rolamento de dano: 217..255 (Gen 1) ou 85..100 (Gen 3).
  int damageRoll(Random rng);

  /// Divisor do rolamento de dano.
  int get damageRollDivisor;
}

// Implementação das regras da primeira geração.
class Gen1Ruleset extends Ruleset {
  const Gen1Ruleset();

  @override
  RulesetKind get kind => RulesetKind.gen1;

  @override
  int maxHp(Creature c) => c.maxHp;

  @override
  int attack(Creature c) => c.attack;

  @override
  int defense(Creature c) => c.defense;

  @override
  int specialAttack(Creature c) => c.special;

  @override
  int specialDefense(Creature c) => c.special;

  @override
  int speed(Creature c) => c.speed;

  @override
  MoveCategory categoryOf(Move move) =>
      move.power <= 0 ? MoveCategory.status : _gen1CategoryFor(move.type);

  @override
  bool rollCrit(Random rng, Creature attacker, Move move) {
    final normal = attacker.species.spd ~/ 2;
    final threshold = move.highCrit ? min(255, normal * 8) : normal;
    return rng.nextInt(256) < threshold;
  }

  @override
  int damageRoll(Random rng) => 217 + rng.nextInt(39);

  @override
  int get damageRollDivisor => 255;
}

const gen1Ruleset = Gen1Ruleset();

/// Regras ativas da réplica do Red (D1: somente Gen 1).
const Ruleset defaultRuleset = gen1Ruleset;
