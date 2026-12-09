import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/ruleset.dart';

Creature _creature({
  int level = 50,
  int ivAtk = 31,
  int ivDef = 31,
  int ivSpAtk = 31,
  int ivSpDef = 31,
  int ivSpd = 31,
  int ivHp = 31,
  Nature nature = Nature.hardy,
}) =>
    Creature(
      speciesId: 'brasito',
      level: level,
      xp: 0,
      hp: 1,
      moves: const [],
      ivHp: ivHp,
      ivAtk: ivAtk,
      ivDef: ivDef,
      ivSpAtk: ivSpAtk,
      ivSpDef: ivSpDef,
      ivSpd: ivSpd,
      nature: nature,
    );

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('Gen 3: fórmula de HP e atributos com IV 31', () {
    final c = _creature();
    // HP: ((2*39+31)*50)/100 + 50 + 10 = 54 + 60 = 114.
    expect(c.gen3MaxHp, 114);
    // Ataque: ((2*52+31)*50)/100 + 5 = 67 + 5 = 72.
    expect(c.gen3Attack, 72);
    // Defesa: ((2*43+31)*50)/100 + 5 = 58 + 5 = 63.
    expect(c.gen3Defense, 63);
    // Especial (base 50): ((2*50+31)*50)/100 + 5 = 65 + 5 = 70.
    expect(c.gen3SpAtk, 70);
    expect(c.gen3SpDef, 70);
    // Velocidade: ((2*65+31)*50)/100 + 5 = 80 + 5 = 85.
    expect(c.gen3Speed, 85);
  });

  test('Gen 3: Natureza aplica ±10% com piso', () {
    final adamant = _creature(nature: Nature.adamant);
    expect(adamant.gen3Attack, 79); // 72 * 1.1 = 79.2
    expect(adamant.gen3SpAtk, 63); // 70 * 0.9 = 63.0
    expect(adamant.gen3Defense, 63);

    final timid = _creature(nature: Nature.timid);
    expect(timid.gen3Speed, 93); // 85 * 1.1 = 93.5
    expect(timid.gen3Attack, 64);
  });

  test('Gen 3: IV 0 e EV 8 alteram o atributo', () {
    final zero = _creature(ivAtk: 0);
    expect(zero.gen3Attack, 57); // ((104)*50)/100 + 5

    final ev = _creature(ivAtk: 0);
    expect(ev.addEv3(Stat5.atk, 8), 8);
    expect(ev.gen3Attack, 58); // +1 pelo EV 8
  });

  test('EV Gen 3 respeita 255 por atributo e 510 no total', () {
    final c = _creature();
    expect(c.addEv3(Stat5.atk, 300), 255);
    expect(c.ev3Atk, 255);
    expect(c.addEv3(Stat5.atk, 10), 0);

    expect(c.addEv3(Stat5.def, 255), 255);
    expect(c.evTotal, 510);
    expect(c.addEv3(Stat5.spe, 8), 0);

    final partial = _creature();
    partial.addEv3(Stat5.atk, 255);
    partial.addEv3(Stat5.def, 255);
    partial.ev3Def = 250;
    expect(partial.addEv3(Stat5.spe, 10), 5);
    expect(partial.evTotal, 510);
  });

  test('Gen 1 e Gen 3 convivem na interface Ruleset', () {
    final c = _creature();
    expect(gen3Ruleset.kind, RulesetKind.gen3);
    expect(gen1Ruleset.kind, RulesetKind.gen1);
    expect(gen3Ruleset.maxHp(c), c.gen3MaxHp);
    expect(gen1Ruleset.maxHp(c), c.maxHp);
    expect(gen1Ruleset.specialAttack(c), c.special);
    expect(gen1Ruleset.specialDefense(c), c.special);
    expect(gen3Ruleset.specialAttack(c), c.gen3SpAtk);
    expect(defaultRuleset.kind, RulesetKind.gen3);
  });

  test('save preserva IV, EV Gen 3 e Natureza', () {
    final c = _creature(nature: Nature.jolly);
    c.addEv3(Stat5.spe, 252);
    final copy = Creature.fromJson(c.toJson());
    expect(copy.ivAtk, 31);
    expect(copy.ev3Spd, 252);
    expect(copy.nature, Nature.jolly);
    expect(copy.gen3Speed, c.gen3Speed);
  });

  test('save antigo sem Gen 3 cai em IV 15 e natureza neutra', () {
    final old = {
      'species': 'brasito',
      'level': 50,
      'xp': 0,
      'hp': 100,
      'moves': const [],
      'dva': 8,
      'evh': 100,
    };
    final c = Creature.fromJson(Map<String, dynamic>.from(old));
    expect(c.ivAtk, 15);
    expect(c.nature, Nature.hardy);
    expect(c.ev3Atk, 0);
    expect(c.evHp, 100, reason: 'stat exp da Gen 1 continua intacta');
  });

  test('Creature.create gera IV 0..31 e natureza válida', () {
    final c = Creature.create('brasito', 5, rng: Random(7));
    for (final iv in [
      c.ivHp,
      c.ivAtk,
      c.ivDef,
      c.ivSpAtk,
      c.ivSpDef,
      c.ivSpd,
    ]) {
      expect(iv, inInclusiveRange(0, 31));
    }
    expect(Nature.values, contains(c.nature));
  });
}
