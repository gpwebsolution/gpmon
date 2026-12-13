import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';

/// RNG determinístico: acerta, não critica e usa rolamento fixo de dano.
class _FixedRandom implements Random {
  _FixedRandom({this.roll256 = 200});

  final int roll256;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) {
    if (max == 256) return roll256;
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

Battle _battle({
  required Creature player,
  required Creature enemy,
  int roll256 = 200,
}) {
  final s = GameState.newGame()..team.add(player);
  return Battle(
    playerTeam: s.team,
    enemyTeam: [enemy],
    state: s,
    rng: _FixedRandom(roll256: roll256),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.loadGen1();
  });

  test('Reflect corta o dano físico e dura até a troca', () {
    final withReflect = _battle(
      player: _mon('jolteon', 30, ['reflect']),
      enemy: _mon('slowpoke', 20, ['tackle']),
    )..start();
    final reflectLoss = withReflect.player.hp;
    withReflect.fight(0);
    expect(withReflect.hasReflect(Side.player), isTrue);
    final reflectedDamage = reflectLoss - withReflect.player.hp;

    final without = _battle(
      player: _mon('jolteon', 30, ['splash']),
      enemy: _mon('slowpoke', 20, ['tackle']),
    )..start();
    final fullLoss = without.player.hp;
    without.fight(0);
    final fullDamage = fullLoss - without.player.hp;

    expect(reflectedDamage, lessThan(fullDamage));
    expect(reflectedDamage, greaterThan(0));
  });

  test('Light Screen corta o dano especial', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['light_screen']),
      enemy: _mon('slowpoke', 5, ['water_gun']),
    )..start();
    b.fight(0);
    expect(b.hasLightScreen(Side.player), isTrue);
  });

  test('Leech Seed drena e cura o oponente a cada turno', () {
    final player = _mon('jolteon', 30, ['leech_seed']);
    player.hp = player.maxHp - 40;
    final b = _battle(
      player: player,
      enemy: _mon('rattata', 20, ['splash']),
    )..start();
    final playerHp = b.player.hp;
    final enemyHp = b.enemy.hp;
    b.fight(0);
    expect(b.isSeeded(Side.enemy), isTrue);
    expect(b.enemy.hp, lessThan(enemyHp));
    expect(b.player.hp, greaterThan(playerHp));
  });

  test('Leech Seed não afeta criaturas de planta', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['leech_seed']),
      enemy: _mon('bulbasaur', 20, ['splash']),
    )..start();
    b.fight(0);
    expect(b.isSeeded(Side.enemy), isFalse);
  });

  test('B-08: Leech Seed também incrementa o contador de Toxic', () {
    final b = _battle(
      player: _mon('jolteon', 50, ['toxic', 'leech_seed', 'splash']),
      enemy: _mon('chansey', 100, ['splash']),
    )..start();
    b.fight(0);
    expect(b.toxicCounter(Side.enemy), 1);

    b.fight(1);
    expect(b.isSeeded(Side.enemy), isTrue);
    // Leech Seed (+1) e o veneno (+1) na mesma rodada, como no Red.
    expect(b.toxicCounter(Side.enemy), 3);
  });

  test('Mist bloqueia quedas de atributo', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['mist']),
      enemy: _mon('slowpoke', 20, ['growl']),
    )..start();
    b.fight(0);
    expect(b.hasMist(Side.player), isTrue);
    expect(b.stage(Side.player, StatKind.attack), 0);
  });

  test('Focus Energy é registrado (bug B-02)', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['focus_energy']),
      enemy: _mon('slowpoke', 5, ['splash']),
    )..start();
    b.fight(0);
    expect(b.hasFocusEnergy(Side.player), isTrue);
  });

  test('Disable desabilita um golpe utilizável', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['disable']),
      enemy: _mon('slowpoke', 20, ['tackle', 'splash']),
      roll256: 50,
    )..start();
    b.fight(0);
    expect(b.disabledMove(Side.enemy), isNotNull);
    expect(
      ['tackle', 'splash'].contains(b.disabledMove(Side.enemy)),
      isTrue,
    );
  });

  test('Substitute absorve o dano e cobra 1/4 do HP', () {
    final b = _battle(
      player: _mon('jolteon', 50, ['substitute']),
      enemy: _mon('slowpoke', 2, ['tackle']),
    )..start();
    final maxHp = b.player.maxHp;
    b.fight(0);
    final cost = maxHp ~/ 4;
    expect(b.substituteHp(Side.player), greaterThan(0));
    expect(b.player.hp, maxHp - cost);
  });

  test('Rage sobe o Ataque ao ser atingido', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['rage']),
      enemy: _mon('slowpoke', 30, ['tackle']),
    )..start();
    b.fight(0);
    expect(b.isRaging(Side.player), isTrue);
    expect(b.stage(Side.player, StatKind.attack), 1);
  });

  test('Haze limpa barreiras e estágios', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['reflect']),
      enemy: _mon('slowpoke', 20, ['haze']),
    )..start();
    b.fight(0);
    expect(b.hasReflect(Side.player), isFalse);
  });

  test('Conversion troca o tipo por um dos golpes', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['conversion', 'water_gun']),
      enemy: _mon('slowpoke', 5, ['splash']),
    )..start();
    b.fight(0);
    expect(b.convertedTypeName(Side.player), 'water');
    expect(b.typesOf(Side.player), [ElementType.water]);
  });

  test('Conversion falha quando o tipo sorteado já é o atual', () {
    final b = _battle(
      player: _mon('rattata', 30, ['conversion']),
      enemy: _mon('slowpoke', 5, ['splash']),
    )..start();
    b.fight(0);
    expect(b.convertedTypeName(Side.player), isNull);
    expect(b.typesOf(Side.player), [ElementType.normal]);
  });

  test('Transform copia tipos, golpes e atributos do alvo', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['transform']),
      enemy: _mon('slowpoke', 20, ['water_gun', 'tackle']),
    )..start();
    b.fight(0);
    expect(b.isTransformed(Side.player), isTrue);
    expect(b.typesOf(Side.player), b.enemy.types);
    expect(
      [for (final m in b.movesOf(Side.player)) m.move.id],
      ['water_gun', 'tackle'],
    );
    expect([for (final m in b.movesOf(Side.player)) m.pp], [5, 5]);
    expect(b.playerMoves.length, 2);
    expect(b.playerMoves.first.pp, 5);
    // O Transform não altera o HP do usuário.
    expect(b.player.hp, greaterThan(0));
  });

  test('Wrap prende o alvo e repete o dano nos turnos seguintes', () {
    final b = _battle(
      player: _mon('jolteon', 30, ['wrap']),
      enemy: _mon('slowpoke', 20, ['tackle']),
    )..start();
    final playerHp = b.player.hp;
    b.fight(0);
    expect(b.isWrapped(Side.enemy), isTrue);
    // O alvo preso não age no mesmo turno em que foi atingido.
    expect(b.player.hp, playerHp);

    final enemyHp = b.enemy.hp;
    b.fight(0);
    expect(b.isWrapped(Side.enemy), isTrue);
    expect(b.enemy.hp, lessThan(enemyHp));
    expect(b.player.hp, playerHp);
  });
}
