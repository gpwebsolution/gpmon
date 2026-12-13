import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';

/// RNG determinístico: acerta, não critica e usa rolamento fixo de dano.
class _FixedRandom implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) {
    if (max == 256) return 200;
    if (max == 39) return 10;
    if (max <= 0) return 0;
    return max ~/ 2;
  }
}

Creature _mon(String species, int level, List<String> moves) {
  final c = Creature.create(species, level, rng: Random(1));
  c.moves = [
    for (final id in moves) MoveSlot(id, Data.moves[id]!.pp),
  ];
  return c;
}

Battle _battle({required Creature player, required Creature enemy}) {
  final s = GameState.newGame()..team.add(player);
  return Battle(
    playerTeam: s.team,
    enemyTeam: [enemy],
    state: s,
    rng: _FixedRandom(),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.loadGen1();
  });

  test('Solar Beam carrega, não gasta PP de novo e só bate no 2º turno', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['solarbeam']),
      enemy: _mon('slowpoke', 40, ['splash']),
    )..start();
    final enemyHp = b.enemy.hp;
    b.fight(0);
    expect(b.isCharging(Side.player), isTrue);
    expect(b.chargingMove(Side.player), 'solarbeam');
    expect(b.enemy.hp, enemyHp);
    expect(b.player.moves[0].pp, Data.moves['solarbeam']!.pp - 1);

    b.fight(0);
    expect(b.isCharging(Side.player), isFalse);
    expect(b.enemy.hp, lessThan(enemyHp));
    expect(b.player.moves[0].pp, Data.moves['solarbeam']!.pp - 1);
  });

  test('Fly deixa o usuário fora de alcance no turno de carga', () {
    final b = _battle(
      player: _mon('jolteon', 40, ['fly']),
      enemy: _mon('slowpoke', 40, ['tackle']),
    )..start();
    final playerHp = b.player.hp;
    b.fight(0);
    expect(b.isCharging(Side.player), isTrue);
    expect(b.player.hp, playerHp);

    b.fight(0);
    expect(b.isCharging(Side.player), isFalse);
    expect(b.player.hp, lessThan(playerHp));
  });

  test('Dig usa CHARGE_EFFECT mas também fica fora de alcance', () {
    final b = _battle(
      player: _mon('jolteon', 40, ['dig']),
      enemy: _mon('slowpoke', 50, ['tackle']),
    )..start();
    final playerHp = b.player.hp;
    b.fight(0);
    expect(b.isCharging(Side.player), isTrue);
    expect(b.player.hp, playerHp);

    b.fight(0);
    expect(b.isCharging(Side.player), isFalse);
    expect(b.player.hp, lessThan(playerHp));
  });

  test('IA também carrega e solta o golpe no turno seguinte', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['splash']),
      enemy: _mon('slowpoke', 40, ['solarbeam']),
    )..start();
    final playerHp = b.player.hp;
    b.fight(0);
    expect(b.isCharging(Side.enemy), isTrue);
    expect(b.player.hp, playerHp);

    b.fight(0);
    expect(b.isCharging(Side.enemy), isFalse);
    expect(b.player.hp, lessThan(playerHp));
  });

  test('Thrash repete por 3–4 turnos e termina em confusão', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['thrash']),
      enemy: _mon('slowpoke', 80, ['splash']),
    )..start();
    final pp = Data.moves['thrash']!.pp;

    b.fight(0);
    expect(b.isThrashing(Side.player), isTrue);
    expect(b.player.moves[0].pp, pp - 1);

    for (var i = 0; i < 3; i++) {
      b.fight(0);
      expect(b.player.moves[0].pp, pp - 1);
    }
    expect(b.isThrashing(Side.player), isFalse);
    expect(b.confusionTurns(Side.player), greaterThan(0));
  });
}
