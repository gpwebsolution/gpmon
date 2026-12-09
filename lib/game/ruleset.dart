/// Regras de cálculo de atributos (D1: Gen 3 ao lado da Gen 1).
library;

import 'dart:math';

import 'data.dart';
import 'models.dart';

enum RulesetKind { gen1, gen3 }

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

class Gen3Ruleset extends Ruleset {
  const Gen3Ruleset();

  @override
  RulesetKind get kind => RulesetKind.gen3;

  @override
  int maxHp(Creature c) => c.gen3MaxHp;

  @override
  int attack(Creature c) => c.gen3Attack;

  @override
  int defense(Creature c) => c.gen3Defense;

  @override
  int specialAttack(Creature c) => c.gen3SpAtk;

  @override
  int specialDefense(Creature c) => c.gen3SpDef;

  @override
  int speed(Creature c) => c.gen3Speed;

  @override
  MoveCategory categoryOf(Move move) =>
      move.power <= 0 ? MoveCategory.status : move.category;

  @override
  bool rollCrit(Random rng, Creature attacker, Move move) =>
      rng.nextInt(move.highCrit ? 4 : 16) == 0;

  @override
  int damageRoll(Random rng) => 85 + rng.nextInt(16);

  @override
  int get damageRollDivisor => 100;
}

const gen1Ruleset = Gen1Ruleset();
const gen3Ruleset = Gen3Ruleset();

/// Padrão adotado na D1; o motor de batalha migra para ele em F33-T2.
const Ruleset defaultRuleset = gen3Ruleset;
