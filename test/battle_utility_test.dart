import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';

/// RNG determinístico: acerta, não critica e usa rolamento fixo.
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

/// Acerta sempre e faz efeitos secundários de 1–100% passarem.
class _AlwaysRandom implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.0;

  @override
  int nextInt(int max) {
    if (max == 256 || max == 100) return 0;
    if (max <= 0) return 0;
    return max ~/ 2;
  }
}

/// Erra sempre (rolagem alta) e falha efeitos secundários.
class _MissRandom implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 1.0;

  @override
  int nextInt(int max) {
    if (max == 256) return 255;
    if (max == 100) return 99;
    if (max <= 0) return 0;
    return max - 1;
  }
}

Creature _mon(String species, int level, List<String> moves) {
  final c = Creature.create(species, level, rng: Random(1));
  c.moves = [
    for (final id in moves) MoveSlot(id, Data.moves[id]!.pp),
  ];
  return c;
}

Battle _battle({
  required Creature player,
  required Creature enemy,
  bool isTrainer = false,
  Random? rng,
}) {
  final s = GameState.newGame()..team.add(player);
  return Battle(
    playerTeam: s.team,
    enemyTeam: [enemy],
    state: s,
    isTrainer: isTrainer,
    trainerName: isTrainer ? 'Rival' : '',
    rng: rng ?? _FixedRandom(),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.loadGen1();
  });

  test('Bide acumula o dano e devolve o dobro ao liberar', () {
    final b = _battle(
      player: _mon('jolteon', 50, ['bide']),
      enemy: _mon('chansey', 100, ['tackle']),
    )..start();

    b.fight(0);
    expect(b.isBiding(Side.player), isTrue);
    expect(b.bideStored(Side.player), greaterThan(0));

    b.fight(0);
    b.fight(0);
    expect(b.isBiding(Side.player), isTrue);
    final stored = b.bideStored(Side.player);
    final enemyHp = b.enemy.hp;

    b.fight(0);
    expect(b.isBiding(Side.player), isFalse);
    final dealt = enemyHp - b.enemy.hp;
    expect(dealt, greaterThanOrEqualTo(stored * 2));
  });

  test('Bide sem ter sofrido dano falha ao liberar', () {
    final b = _battle(
      player: _mon('jolteon', 50, ['bide']),
      enemy: _mon('slowpoke', 80, ['splash']),
    )..start();
    b.fight(0);
    b.fight(0);
    b.fight(0);
    final hp = b.enemy.hp;
    b.fight(0);
    expect(b.isBiding(Side.player), isFalse);
    expect(b.enemy.hp, hp);
  });

  test('Mimic substitui o próprio golpe pelo de um alvo', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['mimic']),
      enemy: _mon('slowpoke', 20, ['tackle', 'splash']),
    )..start();
    b.fight(0);
    final copied = b.player.moves.first.id;
    expect(copied, isNot('mimic'));
    expect(['tackle', 'splash'].contains(copied), isTrue);
  });

  test('Mirror Move usa o último golpe do oponente', () {
    final b = _battle(
      player: _mon('jolteon', 40, ['splash', 'mirror_move']),
      enemy: _mon('slowpoke', 40, ['tackle']),
    )..start();
    b.fight(0);
    final enemyHp = b.enemy.hp;

    b.fight(1);
    expect(b.enemy.hp, lessThan(enemyHp));
  });

  test('Metronome chama um golpe aleatório e o executa', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['metronome']),
      enemy: _mon('slowpoke', 80, ['splash']),
    )..start();
    final ev = b.fight(0);
    final called = ev.where(
      (e) =>
          e.kind == EvKind.useMove &&
          e.moveId != 'metronome' &&
          e.moveId.isNotEmpty,
    );
    expect(called, isNotEmpty);
  });

  test('Teleport encerra a batalha selvagem', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['teleport']),
      enemy: _mon('slowpoke', 40, ['splash']),
    )..start();
    final ev = b.fight(0);
    expect(b.over, isTrue);
    expect(
      ev.any((e) => e.kind == EvKind.end && e.result == BattleResult.run),
      isTrue,
    );
  });

  test('Teleport falha contra treinador', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['teleport']),
      enemy: _mon('slowpoke', 40, ['splash']),
      isTrainer: true,
    )..start();
    b.fight(0);
    expect(b.over, isFalse);
  });

  test('Whirlwind encerra a batalha selvagem', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['whirlwind']),
      enemy: _mon('slowpoke', 40, ['splash']),
    )..start();
    final ev = b.fight(0);
    expect(b.over, isTrue);
    expect(
      ev.any((e) => e.kind == EvKind.end && e.result == BattleResult.run),
      isTrue,
    );
  });

  test('SonicBoom causa 20 de dano fixo', () {
    final b = _battle(
      player: _mon('jolteon', 50, ['sonicboom']),
      enemy: _mon('chansey', 100, ['splash']),
      rng: _AlwaysRandom(),
    )..start();
    final hp = b.enemy.hp;
    b.fight(0);
    expect(hp - b.enemy.hp, 20);
  });

  test('Seismic Toss causa dano igual ao nível', () {
    final b = _battle(
      player: _mon('jolteon', 50, ['seismic_toss']),
      enemy: _mon('chansey', 100, ['splash']),
      rng: _AlwaysRandom(),
    )..start();
    final hp = b.enemy.hp;
    b.fight(0);
    expect(hp - b.enemy.hp, 50);
  });

  test('Super Fang corta o HP do alvo pela metade', () {
    final b = _battle(
      player: _mon('jolteon', 50, ['super_fang']),
      enemy: _mon('chansey', 100, ['splash']),
      rng: _AlwaysRandom(),
    )..start();
    final hp = b.enemy.hp;
    b.fight(0);
    expect(hp - b.enemy.hp, hp ~/ 2);
  });

  test('OHKO derruba o alvo quando o usuário é mais rápido', () {
    final b = _battle(
      player: _mon('jolteon', 100, ['guillotine']),
      enemy: _mon('slowpoke', 5, ['splash']),
      rng: _AlwaysRandom(),
    )..start();
    b.fight(0);
    expect(b.enemy.fainted, isTrue);
  });

  test('OHKO falha quando o usuário é mais lento', () {
    final b = _battle(
      player: _mon('jolteon', 50, ['splash']),
      enemy: _mon('slowpoke', 20, ['guillotine']),
      rng: _AlwaysRandom(),
    )..start();
    final hp = b.player.hp;
    final ev = b.fight(0);
    expect(b.player.hp, hp);
    expect(ev.any((e) => e.text.contains('Mas falhou!')), isTrue);
  });

  test('Explosion derruba o usuário depois do dano', () {
    final b = _battle(
      player: _mon('jolteon', 50, ['selfdestruct']),
      enemy: _mon('chansey', 100, ['splash']),
      rng: _AlwaysRandom(),
    )..start();
    final hp = b.enemy.hp;
    b.fight(0);
    expect(b.player.fainted, isTrue);
    expect(b.enemy.hp, lessThan(hp));
  });

  test('Hyper Beam exige recarga no turno seguinte (sem gastar PP)', () {
    final b = _battle(
      player: _mon('jolteon', 5, ['hyper_beam']),
      enemy: _mon('chansey', 100, ['splash']),
      rng: _AlwaysRandom(),
    )..start();
    b.fight(0);
    expect(b.isRecharging(Side.player), isTrue);
    final pp = b.player.moves[0].pp;

    final ev = b.fight(0);
    expect(b.isRecharging(Side.player), isFalse);
    expect(b.player.moves[0].pp, pp);
    expect(ev.any((e) => e.text.contains('recarregar')), isTrue);
  });

  test('Jump Kick que erra causa 1 de dano no usuário', () {
    final b = _battle(
      player: _mon('jolteon', 50, ['jump_kick']),
      enemy: _mon('chansey', 100, ['splash']),
      rng: _MissRandom(),
    )..start();
    final hp = b.player.hp;
    b.fight(0);
    expect(b.player.hp, hp - 1);
    expect(b.enemy.hp, b.enemy.maxHp);
  });

  test('Swift acerta mesmo com a rolagem de precisão no pior caso', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['swift']),
      enemy: _mon('chansey', 100, ['splash']),
      rng: _MissRandom(),
    )..start();
    final hp = b.enemy.hp;
    b.fight(0);
    expect(b.enemy.hp, lessThan(hp));
  });

  test('Headbutt pode fazer o alvo recuar', () {
    final b = _battle(
      player: _mon('jolteon', 50, ['headbutt']),
      enemy: _mon('chansey', 100, ['splash']),
      rng: _AlwaysRandom(),
    )..start();
    final ev = b.fight(0);
    expect(ev.any((e) => e.text.contains('recuou!')), isTrue);
  });

  test('Recover cura metade do HP máximo', () {
    final b = _battle(
      player: _mon('jolteon', 50, ['recover']),
      enemy: _mon('chansey', 100, ['splash']),
    )..start();
    b.player.hp = b.player.maxHp ~/ 4;
    final before = b.player.hp;
    b.fight(0);
    expect(b.player.hp, before + b.player.maxHp ~/ 2);
  });

  test('Rest cura tudo e deixa o usuário dormindo', () {
    final b = _battle(
      player: _mon('jolteon', 50, ['rest']),
      enemy: _mon('chansey', 100, ['splash']),
    )..start();
    b.player.hp = 1;
    b.player.status = Status.poison;
    b.fight(0);
    expect(b.player.hp, b.player.maxHp);
    expect(b.player.status, Status.sleep);
    expect(b.player.sleepTurns, 2);
  });

  test('Pay Day espalha moedas ao acertar', () {
    final b = _battle(
      player: _mon('jolteon', 50, ['pay_day']),
      enemy: _mon('chansey', 100, ['splash']),
      rng: _AlwaysRandom(),
    )..start();
    final money = b.state.money;
    b.fight(0);
    expect(b.state.money, money + 100);
  });
}
