import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/ruleset.dart';

/// Acerta sempre, não critica e usa o rolamento máximo de dano Gen 3 (100%).
class _Gen3Random implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) {
    if (max == 256) return 0;
    if (max == 16) return 15;
    return max ~/ 2;
  }
}

/// Primeiro `nextInt(16)` é o crítico (0 = acerto); o segundo é o dano (15).
class _Gen3CritRandom implements Random {
  var _sixteenth = 0;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) {
    if (max == 256) return 0;
    if (max == 16) return _sixteenth++ == 0 ? 0 : 15;
    return max ~/ 2;
  }
}

class _FixedRandom implements Random {
  _FixedRandom(this.value);
  final int value;
  int? lastMax;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) {
    lastMax = max;
    return value;
  }
}

Creature _attacker(String moveId, {Nature nature = Nature.adamant}) => Creature(
      speciesId: 'brasito',
      level: 50,
      xp: 0,
      hp: 500,
      moves: [MoveSlot(moveId, Data.moves[moveId]!.pp)],
      ivHp: 31,
      ivAtk: 31,
      ivDef: 31,
      ivSpAtk: 31,
      ivSpDef: 31,
      ivSpd: 31,
      nature: nature,
    );

Creature _defender() => Creature(
      speciesId: 'folhinha',
      level: 50,
      xp: 0,
      hp: 999,
      moves: [MoveSlot('investida', Data.moves['investida']!.pp)],
      ivHp: 31,
      ivAtk: 31,
      ivDef: 31,
      ivSpAtk: 31,
      ivSpDef: 31,
      ivSpd: 31,
    );

int _damageWith(String moveId, Random rng, {bool burn = false}) {
  final s = GameState.newGame();
  final atk = _attacker(moveId);
  if (burn) atk.status = Status.burn;
  s.team.add(atk);
  final def = _defender();
  final battle = Battle(
    playerTeam: s.team,
    enemyTeam: [def],
    state: s,
    rng: rng,
    ruleset: gen3Ruleset,
  );
  battle.start();
  final before = def.hp;
  battle.fight(0);
  return before - def.hp;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('Gen 3: dano físico usa Ataque/Defesa e rolamento 85..100', () {
    // Brasito adamant: ataque 79; Folhinha: defesa 69.
    // ((22 * 40 * 79) / 69) / 50 + 2 = 22.
    expect(_damageWith('investida', _Gen3Random()), 22);
  });

  test('Gen 3: queimadura corta o dano físico pela metade', () {
    // Ataque 79 -> 39: ((22 * 40 * 39) / 69) / 50 + 2 = 11.
    expect(_damageWith('investida', _Gen3Random(), burn: true), 11);
  });

  test('Gen 3: crítico 1/16 dobra o dano no fim', () {
    expect(_damageWith('investida', _Gen3CritRandom()), 44);
  });

  test('D3: Gen 3 usa a categoria declarada do golpe', () {
    final zumbido = Data.moves['zumbido']!;
    final presa = Data.moves['presa_gelada']!;
    expect(gen3Ruleset.categoryOf(zumbido), MoveCategory.special);
    expect(gen3Ruleset.categoryOf(presa), MoveCategory.physical);
    expect(gen1Ruleset.categoryOf(zumbido), MoveCategory.physical);
    expect(gen1Ruleset.categoryOf(presa), MoveCategory.special);
    expect(
        gen3Ruleset.categoryOf(Data.moves['agilidade']!), MoveCategory.status);
  });

  test('Gen 3: dano especial usa Atacar Especial/Defesa Especial', () {
    // Brasito adamant: esp. ataque 63; Folhinha: esp. defesa 69.
    // ((22 * 55 * 63) / 69) / 50 + 2 = 24; Bug vs Planta x2 = 48.
    expect(_damageWith('zumbido', _Gen3Random()), 48);
  });

  test('Gen 3: categoria por golpe vence a regra por tipo', () {
    // Presa Gelada é física na Gen 3 (Gelo é especial na Gen 1).
    // ((22 * 65 * 79) / 69) / 50 + 2 = 34; Gelo vs Planta x2 = 68.
    expect(_damageWith('presa_gelada', _Gen3Random()), 68);
  });

  test('Gen 3: crítico usa 1/16 e golpe de crítico alto 1/4', () {
    final c = _attacker('investida');
    final normal = Data.moves['investida']!;
    final high = Data.moves['ferrao']!;
    final miss = _FixedRandom(1);
    expect(gen3Ruleset.rollCrit(miss, c, normal), isFalse);
    expect(miss.lastMax, 16);
    final hit = _FixedRandom(0);
    expect(gen3Ruleset.rollCrit(hit, c, normal), isTrue);
    final highRoll = _FixedRandom(0);
    expect(gen3Ruleset.rollCrit(highRoll, c, high), isTrue);
    expect(highRoll.lastMax, 4);
    final roll = _FixedRandom(15);
    expect(gen3Ruleset.damageRoll(roll), 100);
    expect(roll.lastMax, 16);
    expect(gen3Ruleset.damageRollDivisor, 100);
  });
}
