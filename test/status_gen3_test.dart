import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/ruleset.dart';

/// RNG previsível: valores por limite de `nextInt` e sequência de doubles.
class _SeqRandom implements Random {
  _SeqRandom({this.ints = const {}, this.doubles = const []});

  final Map<int, int> ints;
  final List<double> doubles;
  var _nextDouble = 0;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() =>
      _nextDouble < doubles.length ? doubles[_nextDouble++] : 0.9;

  @override
  int nextInt(int max) => ints[max] ?? 0;
}

Creature _creature(
  String speciesId, {
  String move = 'treino',
  int level = 100,
}) =>
    Creature(
      speciesId: speciesId,
      level: level,
      xp: 0,
      hp: 500,
      moves: [MoveSlot(move, Data.moves[move]!.pp)],
      ivHp: 31,
      ivAtk: 31,
      ivDef: 31,
      ivSpAtk: 31,
      ivSpDef: 31,
      ivSpd: 31,
      nature: Nature.adamant,
    )..hp = 500;

Battle _battle(
  Creature player, {
  Creature? enemy,
  Random? rng,
  Ruleset ruleset = gen3Ruleset,
}) {
  final foe = enemy ?? _creature('folhinha', level: 1);
  final s = GameState.newGame()..team.add(player);
  return Battle(
    playerTeam: s.team,
    enemyTeam: [foe],
    state: s,
    rng: rng ?? _SeqRandom(),
    ruleset: ruleset,
  );
}

bool _playerUsed(List<BattleEvent> ev) =>
    ev.any((e) => e.kind == EvKind.useMove && e.side == Side.player);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('Gen 3: queimadura e veneno causam 1/8 por turno', () {
    for (final status in [Status.burn, Status.poison]) {
      final p = _creature('brasito')..status = status;
      p.hp = p.maxHp;
      final b = _battle(p);
      b.start();
      b.fight(0);
      expect(p.hp, p.maxHp - max(1, p.maxHp ~/ 8), reason: status.name);
    }
  });

  test('Gen 1 mantém queimadura e veneno em 1/16', () {
    for (final status in [Status.burn, Status.poison]) {
      final p = _creature('brasito')..status = status;
      p.hp = p.maxHp;
      final b = _battle(p, ruleset: gen1Ruleset);
      b.start();
      b.fight(0);
      expect(p.hp, p.maxHp - max(1, p.maxHp ~/ 16), reason: status.name);
    }
  });

  test('Gen 3: toxic aumenta 1/16 a cada turno', () {
    final p = _creature('brasito')..status = Status.toxic;
    p.hp = p.maxHp;
    final b = _battle(p);
    b.start();
    for (var turn = 1; turn <= 3; turn++) {
      final before = p.hp;
      b.fight(0);
      expect(before - p.hp, max(1, p.maxHp * turn ~/ 16),
          reason: 'turno $turn');
    }
  });

  test('Gen 3: sono 2–5 e acorda agindo no último turno', () {
    final rng = _SeqRandom(ints: {100: 0, 4: 3});
    final p = _creature('brasito', level: 1)..moveForTest('sonifero');
    final slow = _battle(p, enemy: _creature('folhinha', level: 80), rng: rng);
    slow.start();
    slow.fight(0);
    expect(slow.enemy.status, Status.sleep);
    expect(slow.enemy.sleepTurns, 5);

    final awake = _creature('brasito')
      ..status = Status.sleep
      ..sleepTurns = 3;
    final b = _battle(awake);
    b.start();
    expect(_playerUsed(b.fight(0)), isFalse);
    expect(_playerUsed(b.fight(0)), isFalse);
    expect(_playerUsed(b.fight(0)), isTrue);
    expect(awake.status, Status.none);
  });

  test('Gen 3: congelamento tem 20% de descongelar por turno', () {
    final thaw = _creature('brasito')..status = Status.freeze;
    final b1 = _battle(thaw, rng: _SeqRandom(ints: {100: 19}));
    b1.start();
    expect(_playerUsed(b1.fight(0)), isTrue);
    expect(thaw.status, Status.none);

    final frozen = _creature('brasito')..status = Status.freeze;
    final b2 = _battle(frozen, rng: _SeqRandom(ints: {100: 20}));
    b2.start();
    expect(_playerUsed(b2.fight(0)), isFalse);
    expect(frozen.status, Status.freeze);
  });

  test('Gen 3: paralisia bloqueia em 25%', () {
    final blocked = _creature('brasito')..status = Status.paralysis;
    final b1 = _battle(blocked, rng: _SeqRandom(doubles: [0.9, 0.24]));
    b1.start();
    expect(_playerUsed(b1.fight(0)), isFalse);

    final acting = _creature('brasito')..status = Status.paralysis;
    final b2 = _battle(acting, rng: _SeqRandom(doubles: [0.9, 0.25]));
    b2.start();
    expect(_playerUsed(b2.fight(0)), isTrue);
  });

  test('Gen 3: confusão dura 2–5 e pode causar dano em si', () {
    final enemy = _creature('folhinha', level: 80);
    final p = _creature('brasito', level: 1)..moveForTest('confusao');
    final b = _battle(p, enemy: enemy);
    b.start();
    b.fight(0);
    expect(b.confusionTurns(Side.enemy), inInclusiveRange(2, 5));

    final enemy2 = _creature('folhinha', level: 80);
    enemy2.hp = enemy2.maxHp;
    final p2 = _creature('brasito')..moveForTest('confusao');
    final b2 = _battle(p2, enemy: enemy2, rng: _SeqRandom(doubles: [0.9, 0.0]));
    b2.start();
    final ev = b2.fight(0);
    expect(enemy2.hp, lessThan(enemy2.maxHp));
    expect(ev.any((e) => e.kind == EvKind.msg && e.text.contains('confuso')),
        isTrue);
  });

  test('Gen 3: toxina aplica toxic e persiste no save', () {
    final enemy = _creature('folhinha', level: 80);
    final p = _creature('brasito')..moveForTest('toxina');
    final b = _battle(p, enemy: enemy);
    b.start();
    b.fight(0);
    expect(enemy.status, Status.toxic);

    final copy = Creature.fromJson(enemy.toJson());
    expect(copy.status, Status.toxic);
  });
}

extension on Creature {
  void moveForTest(String id) {
    moves = [MoveSlot(id, Data.moves[id]!.pp)];
  }
}
