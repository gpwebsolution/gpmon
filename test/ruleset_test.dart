import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/ruleset.dart';

Creature _creature({
  int level = 50,
  int dvAtk = 8,
  int dvDef = 8,
  int dvSpd = 8,
  int dvSpecial = 8,
  int evHp = 0,
}) =>
    Creature(
      speciesId: 'bulbasaur',
      level: level,
      xp: 0,
      hp: 1,
      moves: const [],
      dvAtk: dvAtk,
      dvDef: dvDef,
      dvSpd: dvSpd,
      dvSpecial: dvSpecial,
      evHp: evHp,
    );

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('Gen 1 é o único ruleset ativo', () {
    expect(RulesetKind.values, [RulesetKind.gen1]);
    expect(gen1Ruleset.kind, RulesetKind.gen1);
    expect(defaultRuleset.kind, RulesetKind.gen1);
  });

  test('Ruleset Gen 1 usa HP/especial únicos da geração', () {
    final c = _creature();
    expect(gen1Ruleset.maxHp(c), c.maxHp);
    expect(gen1Ruleset.attack(c), c.attack);
    expect(gen1Ruleset.defense(c), c.defense);
    expect(gen1Ruleset.specialAttack(c), c.special);
    expect(gen1Ruleset.specialDefense(c), c.special);
    expect(gen1Ruleset.speed(c), c.speed);
  });

  test('rolagem de dano e crítico seguem a Gen 1', () {
    final move = Data.moves['tackle']!;
    expect(gen1Ruleset.damageRollDivisor, 255);
    expect(gen1Ruleset.damageRoll(Random(1)), inInclusiveRange(217, 255));
    expect(gen1Ruleset.categoryOf(move), MoveCategory.physical);
  });

  test('save preserva DVs e Stat Exp da Gen 1', () {
    final c =
        _creature(dvAtk: 15, dvDef: 3, dvSpd: 12, dvSpecial: 9, evHp: 5000);
    final copy = Creature.fromJson(c.toJson());
    expect(copy.dvAtk, 15);
    expect(copy.dvDef, 3);
    expect(copy.dvSpd, 12);
    expect(copy.dvSpecial, 9);
    expect(copy.dvHp, Creature.hpDvFrom(15, 3, 12, 9));
    expect(copy.evHp, 5000);
  });

  test('save antigo sem DVs cai no padrão 8 e derivado', () {
    final old = {
      'species': 'bulbasaur',
      'level': 50,
      'xp': 0,
      'hp': 100,
      'moves': const [],
      'evh': 100,
    };
    final c = Creature.fromJson(Map<String, dynamic>.from(old));
    expect(c.dvAtk, 8);
    expect(c.dvDef, 8);
    expect(c.dvSpd, 8);
    expect(c.dvSpecial, 8);
    expect(c.dvHp, Creature.hpDvFrom(8, 8, 8, 8));
    expect(c.evHp, 100, reason: 'stat exp da Gen 1 continua intacta');
  });

  test('Creature.create gera DVs 0..15 e deriva o DV de HP', () {
    final c = Creature.create('bulbasaur', 5, rng: Random(7));
    for (final dv in [c.dvAtk, c.dvDef, c.dvSpd, c.dvSpecial]) {
      expect(dv, inInclusiveRange(0, 15));
    }
    expect(c.dvHp, Creature.hpDvFrom(c.dvAtk, c.dvDef, c.dvSpd, c.dvSpecial));
  });
}
