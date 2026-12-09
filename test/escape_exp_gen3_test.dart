import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/ruleset.dart';

class _RunRandom implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.9;

  @override
  int nextInt(int max) {
    if (max == 256) return 255; // fuga sempre falha até F > 255
    if (max == 39) return 10;
    return max ~/ 2;
  }
}

class _NoCritRandom implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.9;

  @override
  int nextInt(int max) {
    if (max == 256) return 200;
    if (max == 39) return 10;
    return max ~/ 2;
  }
}

Creature _creature(
  String speciesId, {
  int level = 100,
  String move = 'treino',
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
  Creature player,
  Creature enemy, {
  bool trainer = false,
  Random? rng,
}) {
  final s = GameState.newGame()..team.add(player);
  return Battle(
    playerTeam: s.team,
    enemyTeam: [enemy],
    state: s,
    isTrainer: trainer,
    trainerName: trainer ? 'Treinador' : '',
    rng: rng ?? _NoCritRandom(),
    ruleset: gen3Ruleset,
  );
}

int _xpGain(List<BattleEvent> ev) {
  final msg = ev
      .firstWhere((e) => e.kind == EvKind.msg && e.text.contains('ganhou'))
      .text;
  return int.parse(RegExp(r'ganhou (\d+) XP').firstMatch(msg)!.group(1)!);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('Gen 3: foge sempre quando é mais rápido', () {
    final b = _battle(_creature('brasito'), _creature('folhinha', level: 1));
    b.start();
    final ev = b.run();
    expect(b.over, isTrue);
    expect(ev.any((e) => e.result == BattleResult.run), isTrue);
  });

  test('Gen 3: fuga por tentativas vence quando F passa de 255', () {
    final b = _battle(
      _creature('brasito', level: 1),
      _creature('folhinha', level: 100),
      rng: _RunRandom(),
    );
    b.start();
    var tries = 0;
    while (!b.over && tries++ < 20) {
      b.run();
    }
    expect(b.over, isTrue);
    expect(tries, greaterThan(1));
    expect(tries, lessThanOrEqualTo(20));
  });

  test('Gen 3: EXP de treinador é 1,5× o selvagem', () {
    final wild = _battle(_creature('brasito', move: 'brasa'),
        _creature('folhinha', level: 5)..hp = 1);
    wild.start();
    final wildGain = _xpGain(wild.fight(0));

    final trainer = _battle(_creature('brasito', move: 'brasa'),
        _creature('folhinha', level: 5)..hp = 1,
        trainer: true);
    trainer.start();
    final trainerGain = _xpGain(trainer.fight(0));

    final base = Data.species['folhinha']!.xpYield * 5;
    expect(wildGain, base ~/ 7);
    expect(trainerGain, (base * 1.5).floor() ~/ 7);
    expect(trainerGain, greaterThan(wildGain));
  });
}
