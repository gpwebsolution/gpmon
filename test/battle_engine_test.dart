import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';

Battle _battle(
  List<Creature> team, {
  int enemyLevel = 20,
  String enemyId = 'caterpie',
  int seed = 1,
}) {
  final s = GameState.newGame()..team.addAll(team);
  final foe = Creature.create(enemyId, enemyLevel);
  return Battle(
    playerTeam: s.team,
    enemyTeam: [foe],
    state: s,
    rng: Random(seed),
  );
}

/// RNG determinístico: nunca erra golpe de 100%, nunca tira crítico e usa
/// sempre o mesmo rolamento de dano (227/255). Substitui seeds frágeis.
class _NoCritRandom implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) {
    if (max == 256) {
      return 200; // acerta precisão 100%, abaixo de qualquer crítico
    }
    if (max == 39) {
      return 10; // rolamento fixo de dano
    }
    return max ~/ 2;
  }
}

/// RNG com fila fixa para as chamadas de 0..255 (captura/precisão).
class _QueuedRandom implements Random {
  _QueuedRandom(this._values);

  final List<int> _values;
  int _cursor = 0;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) {
    if (max == 256) return _values[_cursor++];
    return max ~/ 2;
  }
}

/// RNG que sempre acerta e sempre tira crítico, com dano fixo.
class _AlwaysCritRandom implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) {
    if (max == 256) return 0; // crítico e precisão
    if (max == 39) return 10; // rolamento fixo de dano
    return max ~/ 2;
  }
}

/// RNG que alterna o desempate de velocidade e mantém os demais rolagens
/// previsíveis (acerta, não critica, dano fixo).
class _TieRandom implements Random {
  int ties = 0;

  @override
  bool nextBool() => (ties++).isEven;

  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) {
    if (max == 256) return 200;
    if (max == 39) return 10;
    return max ~/ 2;
  }
}

Battle _winAgainstDummy(Creature c, {int dummyLevel = 1}) {
  final s = GameState.newGame()..team.add(c);
  final foe = Creature.create('caterpie', dummyLevel)..hp = 1;
  final b = Battle(
    playerTeam: s.team,
    enemyTeam: [foe],
    state: s,
    rng: _NoCritRandom(),
  );
  b.start();
  var guard = 0;
  while (!b.over && guard++ < 10) {
    b.fight(0);
  }
  return b;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('curvas de XP: fast < medium < slow', () {
    for (var lv = 5; lv <= 40; lv += 5) {
      final f = Data.xpForLevel(lv, Growth.fast);
      final m = Data.xpForLevel(lv, Growth.medium);
      final s = Data.xpForLevel(lv, Growth.slow);
      expect(f, lessThan(m));
      expect(m, lessThan(s));
    }
  });

  test('DV influencia os atributos', () {
    Creature make(int atkDv) => Creature.create('bulbasaur', 50)
      ..dvAtk = atkDv
      ..dvDef = 8
      ..dvSpd = 8
      ..dvSpecial = 8
      ..dvHp = 8
      ..evAtk = 0
      ..evHp = 0;
    final low = make(0);
    final high = make(14);
    expect(high.attack, greaterThan(low.attack));
    expect(high.maxHp, equals(low.maxHp));
    // O DV de HP da Gen 1 é derivado do bit menos significativo dos outros.
    final odd = make(15);
    expect(odd.maxHp, isNot(equals(low.maxHp)));
  });

  test('fórmula de atributos da Gen 1 usa (base + DV) * 2', () {
    final c = Creature.create('bulbasaur', 50)
      ..dvAtk = 0
      ..evAtk = 0;
    expect(c.attack, 54); // ((49 + 0) * 2 * 50) / 100 + 5
    final d = Creature.create('bulbasaur', 50)
      ..dvAtk = 15
      ..evAtk = 0;
    expect(d.attack, 69); // ((49 + 15) * 2 * 50) / 100 + 5
  });

  test('bônus de stat exp usa ceil(sqrt(EV)) / 4', () {
    expect(Creature.statExpBonus(0), 0);
    expect(Creature.statExpBonus(10), 1); // ceil(3.16) = 4, 4 / 4 = 1
    expect(Creature.statExpBonus(16), 1);
    expect(Creature.statExpBonus(64), 2);
    expect(Creature.statExpBonus(144), 3);
    expect(Creature.statExpBonus(65535), 64);
  });

  test('limiar de crítico alto usa metade da Velocidade-base', () {
    expect(Battle.critThreshold(100, highCrit: false), 50);
    expect(Battle.critThreshold(100, highCrit: true), 255);
    expect(Battle.critThreshold(20, highCrit: true), 80);
    expect(Battle.critThreshold(20, highCrit: false), 10);
  });

  test('status e DVs persistem no JSON', () {
    final c = Creature.create('squirtle', 9)
      ..status = Status.paralysis
      ..sleepTurns = 2
      ..dvAtk = 15
      ..evSpd = 40;
    final r = Creature.fromJson(c.toJson());
    expect(r.status, Status.paralysis);
    expect(r.sleepTurns, 2);
    expect(r.dvAtk, 15);
    expect(r.evSpd, 40);
  });

  test('texto "usou" vem antes da animação e carrega moveId', () {
    final p = Creature.create('bulbasaur', 20)
      ..moves = [MoveSlot('ember', Data.moves['ember']!.pp)];
    final b = _battle([p], enemyLevel: 20, enemyId: 'caterpie', seed: 21);
    b.start();
    final ev = b.fight(0);
    final use =
        ev.indexWhere((e) => e.kind == EvKind.useMove && e.side == Side.player);
    final say = ev.lastIndexWhere(
        (e) => e.kind == EvKind.msg && e.text.contains('usou'), use - 1);
    expect(say, greaterThanOrEqualTo(0));
    expect(use, greaterThan(say));
    expect(ev[use].moveId, 'ember');
  });

  test('efetividade vem depois da barra de HP', () {
    final p = Creature.create('bulbasaur', 50)
      ..moves = [MoveSlot('ember', Data.moves['ember']!.pp)];
    final b = _battle([p], enemyLevel: 5, enemyId: 'caterpie', seed: 23);
    b.start();
    final ev = b.fight(0);
    final hp =
        ev.indexWhere((e) => e.kind == EvKind.hp && e.side == Side.enemy);
    final eff = ev.indexWhere((e) => e.kind == EvKind.effectiveness);
    expect(hp, greaterThanOrEqualTo(0));
    expect(eff, greaterThan(hp));
    expect(ev[eff].multiplier, greaterThan(1));
  });

  test('veneno também emite statusTick antes do dano de fim de turno', () {
    final p = Creature.create('bulbasaur', 50)
      ..moves = [MoveSlot('agility', Data.moves['agility']!.pp)];
    final b = _battle([p], enemyLevel: 50, seed: 29);
    b.enemy.status = Status.poison;
    b.start();
    final ev = b.fight(0);
    final tick = ev.indexWhere((e) => e.kind == EvKind.statusTick);
    expect(tick, greaterThanOrEqualTo(0));
    expect(
        ev
            .skip(tick + 1)
            .any((e) => e.kind == EvKind.hp && e.side == Side.enemy),
        isTrue);
  });

  test('golpe de prioridade age antes de inimigo mais rápido', () {
    final p = Creature.create('bulbasaur', 5)
      ..moves = [MoveSlot('quick_attack', Data.moves['quick_attack']!.pp)];
    final b = _battle([p], enemyLevel: 40, enemyId: 'squirtle', seed: 3);
    b.start();
    final ev = b.fight(0);
    final firstMove = ev.firstWhere((e) => e.kind == EvKind.useMove);
    expect(firstMove.side, Side.player);
  });

  test('golpe múltiplo atinge pelo menos duas vezes', () {
    final p = Creature.create('bulbasaur', 50)
      ..moves = [MoveSlot('fury_attack', Data.moves['fury_attack']!.pp)];
    final b = _battle([p], enemyLevel: 50, enemyId: 'squirtle', seed: 7);
    b.start();
    final ev = b.fight(0);
    final hits =
        ev.where((e) => e.kind == EvKind.hp && e.side == Side.enemy).length;
    expect(hits, greaterThanOrEqualTo(2));
  });

  test('golpe de atributo altera estágio', () {
    final p = Creature.create('bulbasaur', 50)
      ..moves = [MoveSlot('agility', Data.moves['agility']!.pp)];
    final b = _battle([p], enemyLevel: 50, seed: 5);
    b.start();
    final ev = b.fight(0);
    final change = ev.firstWhere((e) => e.kind == EvKind.statChange);
    expect(change.side, Side.player);
    expect(change.stat, StatKind.speed);
    expect(change.value, 2);
  });

  test('veneno causa dano no fim do turno', () {
    final p = Creature.create('bulbasaur', 50)
      ..moves = [MoveSlot('agility', Data.moves['agility']!.pp)];
    final b = _battle([p], enemyLevel: 50, seed: 9);
    b.enemy.status = Status.poison;
    final before = b.enemy.hp;
    b.start();
    b.fight(0);
    expect(b.enemy.hp, lessThan(before));
    expect(b.enemy.status, Status.poison);
  });

  test('recuo fere o usuário', () {
    final p = Creature.create('bulbasaur', 50)
      ..moves = [MoveSlot('take_down', Data.moves['take_down']!.pp)];
    final b = _battle([p], enemyLevel: 50, enemyId: 'squirtle', seed: 11);
    final before = p.hp;
    b.start();
    b.fight(0);
    expect(p.hp, lessThan(before));
  });

  test('dreno recupera HP do usuário', () {
    final p = Creature.create('caterpie', 50)
      ..hp = 10
      ..moves = [MoveSlot('absorb', Data.moves['absorb']!.pp)];
    final b = _battle([p], enemyLevel: 5, enemyId: 'squirtle', seed: 13);
    final before = p.hp;
    b.start();
    b.fight(0);
    expect(p.hp, greaterThan(before));
  });

  test('XP é dividido entre participantes', () {
    final a = Creature.create('bulbasaur', 40);
    final d = Creature.create('squirtle', 40);
    final b = _battle([a, d], enemyLevel: 3, enemyId: 'caterpie', seed: 17);
    b.start();
    final axp = a.xp;
    final dxp = d.xp;
    b.forceSwitch(1);
    var guard = 0;
    while (!b.over && guard++ < 30) {
      b.fight(0);
    }
    expect(b.over, isTrue);
    expect(a.xp, greaterThan(axp));
    expect(d.xp, greaterThan(dxp));
  });

  test('estilo MUDANÇA oferece troca após derrotar inimigo de treinador', () {
    for (final style in ['shift', 'set']) {
      final s = GameState.newGame()
        ..team.addAll([
          Creature.create('bulbasaur', 70)
            ..moves = [MoveSlot('tackle', Data.moves['tackle']!.pp)],
          Creature.create('squirtle', 10),
        ]);
      final b = Battle(
        playerTeam: s.team,
        enemyTeam: [
          Creature.create('caterpie', 2),
          Creature.create('caterpie', 2),
        ],
        state: s,
        isTrainer: true,
        battleStyle: style,
        trainerName: 'Davi',
        rng: _NoCritRandom(),
      );
      b.start();
      var guard = 0;
      var offered = false;
      while (!b.over && guard++ < 20 && !offered) {
        offered = b.fight(0).any((e) => e.kind == EvKind.offerSwitch);
      }
      expect(offered, style == 'shift', reason: 'estilo $style');
    }
  });

  test('captura em batalha de treinador gasta a esfera e desvia', () {
    final s = GameState.newGame()..team.add(Creature.create('bulbasaur', 20));
    final b = Battle(
      playerTeam: s.team,
      enemyTeam: [Creature.create('caterpie', 5)],
      state: s,
      isTrainer: true,
      trainerName: 'Davi',
      rng: Random(3),
    );
    final before = s.itemCount('poke_ball');
    final ev = b.useBall();
    expect(ev.any((e) => e.kind == EvKind.ballThrow), isTrue);
    expect(ev.any((e) => e.kind == EvKind.ballBlocked), isTrue);
    expect(ev.any((e) => e.kind == EvKind.msg && e.text.contains('bloqueou')),
        isTrue);
    expect(s.itemCount('poke_ball'), before - 1);
  });

  test('esfera mestra captura sempre e é consumida', () {
    final b = _battle([Creature.create('bulbasaur', 20)], enemyLevel: 30);
    b.state.items['master_ball'] = 1;
    final ev = b.useBall('master_ball');
    expect(b.ballUsed, 'master_ball');
    expect(b.state.itemCount('master_ball'), 0);
    expect(ev.any((e) => e.kind == EvKind.caught), isTrue);
    expect(b.captured, isNotNull);
    expect(b.over, isTrue);
  });

  test('balanços da Grande Esfera usam BallFactor2 200 do Red', () {
    final s = GameState.newGame()..team.add(Creature.create('bulbasaur', 20));
    final b = Battle(
      playerTeam: s.team,
      enemyTeam: [Creature.create('bulbasaur', 30)],
      state: s,
      // Rand1=100 para a captura; os demais valores cobrem o turno do inimigo.
      rng: _QueuedRandom([100, ...List.filled(64, 0)]),
    );
    b.state.items['great_ball'] = 1;
    final ev = b.useBall('great_ball');
    // Rand1=100 > catchRate=45 falha; X=127, Y=22, Z=10 → 1 balanço.
    expect(ev.any((e) => e.kind == EvKind.shake && e.value == 1), isTrue);
  });

  test('esfera especial aplica seu fator e define a arte', () {
    final b = _battle([Creature.create('bulbasaur', 20)]);
    b.state.items['great_ball'] = 1;
    final ev = b.useBall('great_ball');
    expect(b.ballUsed, 'great_ball');
    expect(b.state.itemCount('great_ball'), 0);
    expect(ev.any((e) => e.kind == EvKind.ballThrow), isTrue);
  });

  test('poção especial usa o amount do item', () {
    final c = Creature.create('bulbasaur', 20);
    final b = _battle([c]);
    c.hp = 1;
    b.state.items['super_potion'] = 1;
    final ev = b.usePotion(0, 'super_potion');
    expect(
        ev.any((e) => e.kind == EvKind.msg && e.text.contains('Super Poção')),
        isTrue);
    expect(b.state.itemCount('super_potion'), 0);
  });

  test('dano especial é determinístico sem crítico (RNG fake)', () {
    int damage(int specialDv) {
      final s = GameState.newGame();
      final p = Creature.create('bulbasaur', 50, rng: Random(1))
        ..moves = [MoveSlot('ember', Data.moves['ember']!.pp)]
        ..dvAtk = 8
        ..dvDef = 8
        ..dvSpd = 8
        ..dvSpecial = specialDv;
      final foe = Creature.create('squirtle', 50, rng: Random(2))
        ..dvDef = 8
        ..dvSpecial = 8;
      s.team.add(p);
      final b = Battle(
        playerTeam: s.team,
        enemyTeam: [foe],
        state: s,
        rng: _NoCritRandom(),
      );
      final ev = b.fight(0);
      return ev
          .firstWhere((e) => e.kind == EvKind.hp && e.side == Side.enemy)
          .value;
    }

    expect(damage(15), greaterThan(damage(0)));
  });

  test('insígnia de Ataque aumenta o dano físico do jogador', () {
    int damage(int badges) {
      final s = GameState.newGame()..badges = badges;
      final p = Creature.create('bulbasaur', 50, rng: Random(1))
        ..moves = [MoveSlot('tackle', Data.moves['tackle']!.pp)]
        ..dvAtk = 8
        ..dvDef = 8
        ..dvSpd = 8
        ..dvSpecial = 8;
      final foe = Creature.create('squirtle', 50, rng: Random(2))
        ..dvAtk = 8
        ..dvDef = 8
        ..dvSpd = 8
        ..dvSpecial = 8;
      s.team.add(p);
      final b = Battle(
        playerTeam: s.team,
        enemyTeam: [foe],
        state: s,
        rng: _NoCritRandom(),
      );
      final ev = b.fight(0);
      return ev
          .firstWhere((e) => e.kind == EvKind.hp && e.side == Side.enemy)
          .value;
    }

    expect(damage(1), greaterThan(damage(0)));
  });

  test('crítico ignora bônus de insígnia (usa stats base)', () {
    int damage(int badges) {
      final s = GameState.newGame()..badges = badges;
      final p = Creature.create('bulbasaur', 50, rng: Random(1))
        ..moves = [MoveSlot('tackle', Data.moves['tackle']!.pp)]
        ..dvAtk = 8
        ..dvDef = 8
        ..dvSpd = 8
        ..dvSpecial = 8;
      final foe = Creature.create('squirtle', 50, rng: Random(2))
        ..dvAtk = 8
        ..dvDef = 8
        ..dvSpd = 8
        ..dvSpecial = 8;
      s.team.add(p);
      final b = Battle(
        playerTeam: s.team,
        enemyTeam: [foe],
        state: s,
        rng: _AlwaysCritRandom(),
      );
      final ev = b.fight(0);
      return ev
          .firstWhere((e) => e.kind == EvKind.hp && e.side == Side.enemy)
          .value;
    }

    expect(damage(1), damage(0));
  });

  test('tóxico aumenta 1/16 por turno (contador do Red)', () {
    final p = Creature.create('bulbasaur', 100)
      ..status = Status.toxic
      ..moves = [MoveSlot('agility', Data.moves['agility']!.pp)];
    final b = _battle([p], enemyLevel: 1, enemyId: 'caterpie', seed: 3);
    b.start();
    final ticks = <int>[];
    for (var i = 0; i < 3; i++) {
      final ev = b.fight(0);
      ticks.add(ev
          .firstWhere(
              (e) => e.kind == EvKind.statusTick && e.side == Side.player)
          .value);
    }
    final base = max(1, p.maxHp ~/ 16);
    expect(ticks, [base, base * 2, base * 3]);
  });

  test('paralisia total usa o limiar 63/256 do Red', () {
    final p = Creature.create('bulbasaur', 20)
      ..status = Status.paralysis
      ..moves = [MoveSlot('agility', Data.moves['agility']!.pp)];
    final s = GameState.newGame()..team.add(p);
    final b = Battle(
      playerTeam: s.team,
      enemyTeam: [Creature.create('caterpie', 1)],
      state: s,
      rng: _AlwaysCritRandom(),
    );
    b.start();
    final ev = b.fight(0);
    expect(ev.any((e) => e.kind == EvKind.useMove && e.side == Side.player),
        isFalse);
    expect(ev.any((e) => e.kind == EvKind.statusBlock && e.side == Side.player),
        isTrue);
  });

  test('acordar consome o turno na Gen 1', () {
    final p = Creature.create('bulbasaur', 100)
      ..status = Status.sleep
      ..sleepTurns = 1
      ..moves = [MoveSlot('tackle', Data.moves['tackle']!.pp)];
    final b = _battle([p], enemyLevel: 1, enemyId: 'caterpie', seed: 13);
    b.start();
    final ev = b.fight(0);
    expect(ev.any((e) => e.kind == EvKind.useMove && e.side == Side.player),
        isFalse);
    expect(p.status, Status.none);
    expect(ev.any((e) => e.kind == EvKind.msg && e.text.contains('acordou')),
        isTrue);
  });

  test('IA troca de criatura quando está congelada', () {
    final s = GameState.newGame();
    final p = Creature.create('bulbasaur', 50)
      ..moves = [MoveSlot('agility', Data.moves['agility']!.pp)];
    s.team.add(p);
    final congelada = Creature.create('caterpie', 20)..status = Status.freeze;
    final b = Battle(
      playerTeam: s.team,
      enemyTeam: [congelada, Creature.create('squirtle', 20)],
      state: s,
      isTrainer: true,
      trainerName: 'Davi',
      rng: Random(4),
    );
    final ev = b.fight(0);
    expect(
        ev.any((e) => e.kind == EvKind.recall && e.side == Side.enemy), isTrue);
    expect(ev.any((e) => e.kind == EvKind.sendOut && e.side == Side.enemy),
        isTrue);
  });

  test('XP de treinador vale 1,5× o de selvagem', () {
    int gain(bool trainer) {
      final s = GameState.newGame();
      final p = Creature.create('bulbasaur', 99)
        ..moves = [MoveSlot('tackle', Data.moves['tackle']!.pp)];
      s.team.add(p);
      final b = Battle(
        playerTeam: s.team,
        enemyTeam: [Creature.create('caterpie', 5)],
        state: s,
        isTrainer: trainer,
        trainerName: trainer ? 'Davi' : '',
        rng: _NoCritRandom(),
      );
      final before = p.xp;
      b.fight(0);
      return p.xp - before;
    }

    expect(gain(true), greaterThan(gain(false)));
  });

  test('congelamento não termina sozinho na Gen 1', () {
    final p = Creature.create('bulbasaur', 100)
      ..status = Status.freeze
      ..moves = [MoveSlot('tackle', Data.moves['tackle']!.pp)];
    final b = _battle([p], enemyLevel: 1, enemyId: 'squirtle', seed: 11);
    b.start();
    for (var i = 0; i < 5; i++) {
      b.fight(0);
    }
    expect(p.status, Status.freeze);
  });

  test('sono dura de 1 a 7 turnos', () {
    var found = false;
    for (var seed = 2; seed < 80; seed++) {
      final p = Creature.create('bulbasaur', 100)
        ..moves = [MoveSlot('spore', Data.moves['spore']!.pp)];
      final b = _battle([p], enemyLevel: 100, enemyId: 'caterpie', seed: seed);
      b.start();
      b.fight(0);
      if (b.enemy.status == Status.sleep) {
        expect(b.enemy.sleepTurns, inInclusiveRange(1, 7));
        found = true;
        break;
      }
    }
    expect(found, isTrue);
  });

  test('efeito secundário não afeta alvo do mesmo tipo do golpe', () {
    for (var seed = 0; seed < 100; seed++) {
      final p = Creature.create('squirtle', 100)
        ..moves = [MoveSlot('poison_sting', Data.moves['poison_sting']!.pp)];
      final b = _battle([p], enemyLevel: 100, enemyId: 'ekans', seed: seed);
      b.start();
      b.fight(0);
      expect(b.enemy.status, isNot(Status.poison));
    }
  });

  test('desempate de velocidade usa RNG e não favorece o jogador', () {
    final rng = _TieRandom();
    var playerFirst = 0;
    const runs = 100;
    for (var i = 0; i < runs; i++) {
      final p = Creature.create('bulbasaur', 20)
        ..dvSpd = 8
        ..moves = [MoveSlot('tackle', Data.moves['tackle']!.pp)];
      final e = Creature.create('bulbasaur', 20)
        ..dvSpd = 8
        ..moves = [MoveSlot('tackle', Data.moves['tackle']!.pp)];
      final s = GameState.newGame()..team.add(p);
      final b = Battle(
        playerTeam: s.team,
        enemyTeam: [e],
        state: s,
        rng: rng,
      );
      b.start();
      final ev = b.fight(0);
      final first = ev.firstWhere((x) => x.kind == EvKind.useMove);
      if (first.side == Side.player) playerFirst++;
    }
    expect(rng.ties, runs);
    expect(playerFirst, runs ~/ 2);
  });

  test('resolveForget troca o golpe escolhido pelo novo', () {
    final c = Creature.create('bulbasaur', 12)
      ..xp = Data.xpForLevel(13, Growth.mediumSlow) - 1
      ..moves = [
        MoveSlot('tackle', Data.moves['tackle']!.pp),
        MoveSlot('ember', Data.moves['ember']!.pp),
        MoveSlot('harden', Data.moves['harden']!.pp),
        MoveSlot('growl', Data.moves['growl']!.pp),
      ];
    final b = _winAgainstDummy(c);
    expect(b.hasPendingLearn, isTrue);
    expect(b.pendingLearnMove?.id, 'vine_whip');
    final msg = b.resolveForget(1);
    expect(c.moves.last.id, 'vine_whip');
    expect(c.moves.any((m) => m.id == 'ember'), isFalse);
    expect(msg, contains('esqueceu ${Data.moves['ember']!.name}'));
    expect(msg, contains('aprendeu ${Data.moves['vine_whip']!.name}'));
    expect(b.hasPendingLearn, isFalse);
  });

  test('resolveForget(-1) descarta o golpe novo', () {
    final c = Creature.create('bulbasaur', 12)
      ..xp = Data.xpForLevel(13, Growth.mediumSlow) - 1
      ..moves = [
        MoveSlot('tackle', Data.moves['tackle']!.pp),
        MoveSlot('ember', Data.moves['ember']!.pp),
        MoveSlot('harden', Data.moves['harden']!.pp),
        MoveSlot('growl', Data.moves['growl']!.pp),
      ];
    final b = _winAgainstDummy(c);
    final msg = b.resolveForget(-1);
    expect(c.moves.any((m) => m.id == 'vine_whip'), isFalse);
    expect(c.moves.length, 4);
    expect(msg, contains('não aprendeu ${Data.moves['vine_whip']!.name}'));
    expect(b.hasPendingLearn, isFalse);
  });

  test('fila de dois aprendizados resolve em ordem', () {
    final c = Creature.create('butterfree', 14)
      ..xp = Data.xpForLevel(15, Growth.medium) - 1
      ..moves = [
        MoveSlot('quick_attack', Data.moves['quick_attack']!.pp),
        MoveSlot('ember', Data.moves['ember']!.pp),
        MoveSlot('harden', Data.moves['harden']!.pp),
        MoveSlot('growl', Data.moves['growl']!.pp),
      ];
    final b = _winAgainstDummy(c, dummyLevel: 100);
    expect(c.level, 16);
    expect(b.pendingLearnMove?.id, 'poisonpowder');
    b.resolveForget(-1);
    expect(b.pendingLearnMove?.id, 'stun_spore');
    b.resolveForget(-1);
    expect(b.hasPendingLearn, isFalse);
  });

  test('nível 100 trava o XP e não sobe mais', () {
    final p = Creature.create('bulbasaur', 100)
      ..moves = [MoveSlot('tackle', Data.moves['tackle']!.pp)];
    final b = _winAgainstDummy(p, dummyLevel: 1);
    expect(p.level, 100);
    expect(p.xp, Data.xpForLevel(100, p.growth));
    expect(b.hasPendingLearn, isFalse);
  });

  test('participante fora de campo esquece o mais fraco sem prompt', () {
    final a = Creature.create('bulbasaur', 6)
      ..xp = Data.xpForLevel(7, Growth.mediumSlow) - 1
      ..moves = [
        MoveSlot('tackle', Data.moves['tackle']!.pp),
        MoveSlot('ember', Data.moves['ember']!.pp),
        MoveSlot('harden', Data.moves['harden']!.pp),
        MoveSlot('growl', Data.moves['growl']!.pp),
      ];
    final d = Creature.create('squirtle', 50)
      ..moves = [MoveSlot('tackle', Data.moves['tackle']!.pp)];
    final s = GameState.newGame()..team.addAll([a, d]);
    final foe = Creature.create('caterpie', 1)..hp = 1;
    final b = Battle(
      playerTeam: s.team,
      enemyTeam: [foe],
      state: s,
      rng: _NoCritRandom(),
    );
    b.start();
    b.forceSwitch(1);
    final ev = b.fight(0);
    expect(b.hasPendingLearn, isFalse);
    expect(ev.any((e) => e.kind == EvKind.learnPrompt), isFalse);
    expect(a.moves.any((m) => m.id == 'leech_seed'), isTrue);
    expect(a.moves.length, 4);
    expect(ev.any((e) => e.kind == EvKind.msg && e.text.contains('esqueceu')),
        isTrue);
  });

  test('ordem do Red: subiu → levelUp → prompt de golpe', () {
    final c = Creature.create('bulbasaur', 12)
      ..xp = Data.xpForLevel(13, Growth.mediumSlow) - 1
      ..moves = [
        MoveSlot('tackle', Data.moves['tackle']!.pp),
        MoveSlot('ember', Data.moves['ember']!.pp),
        MoveSlot('harden', Data.moves['harden']!.pp),
        MoveSlot('growl', Data.moves['growl']!.pp),
      ];
    final s = GameState.newGame()..team.add(c);
    final foe = Creature.create('caterpie', 1)..hp = 1;
    final b = Battle(
      playerTeam: s.team,
      enemyTeam: [foe],
      state: s,
      rng: _NoCritRandom(),
    );
    b.start();
    final ev = b.fight(0);
    final upMsg = ev.indexWhere(
        (e) => e.kind == EvKind.msg && e.text.contains('subiu para o nível'));
    final up = ev.indexWhere((e) => e.kind == EvKind.levelUp);
    final prompt = ev.indexWhere((e) => e.kind == EvKind.learnPrompt);
    expect(upMsg, greaterThanOrEqualTo(0));
    expect(up, greaterThan(upMsg));
    expect(prompt, greaterThan(up));
  });

  test('precisão usa a tabela exata do Red, truncando por passo', () {
    expect(
        Battle.accuracyThreshold(100, accuracyStage: 0, evasionStage: 0), 255);
    expect(
        Battle.accuracyThreshold(95, accuracyStage: 0, evasionStage: 0), 242);
    // 242 × 66/100 = 159; a fórmula 2+s/2 daria 161.
    expect(
        Battle.accuracyThreshold(95, accuracyStage: -1, evasionStage: 0), 159);
    expect(
        Battle.accuracyThreshold(95, accuracyStage: 0, evasionStage: 1), 159);
    // 255 × 25/100 = 63; 63 × 25/100 = 15.
    expect(
        Battle.accuracyThreshold(100, accuracyStage: -6, evasionStage: 6), 15);
  });

  test('dano base tem teto de 999 antes de STAB/tipo', () {
    const capMove = Move(
      id: 'teste_cap',
      name: 'Teste',
      type: ElementType.dragon,
      category: MoveCategory.special,
      power: 9999,
      accuracy: 100,
      pp: 10,
    );
    Data.moves['teste_cap'] = capMove;
    addTearDown(() => Data.moves.remove('teste_cap'));
    final p = Creature.create('bulbasaur', 100)
      ..moves = [MoveSlot('teste_cap', 10)];
    final s = GameState.newGame()..team.add(p);
    final b = Battle(
      playerTeam: s.team,
      enemyTeam: [Creature.create('squirtle', 100)],
      state: s,
      rng: _NoCritRandom(),
    );
    b.start();
    final ev = b.fight(0);
    final hit =
        ev.firstWhere((e) => e.kind == EvKind.hp && e.side == Side.enemy);
    // 999 é o teto antes de STAB/tipo; sem STAB nem fraqueza, o sorteio
    // 217..255 vem depois (227/255 no RNG de teste).
    expect(hit.value, 999 * 227 ~/ 255);
  });

  test('dano tem piso de 1', () {
    const weakMove = Move(
      id: 'teste_weak',
      name: 'Teste',
      type: ElementType.fire,
      category: MoveCategory.special,
      power: 1,
      accuracy: 100,
      pp: 10,
      priority: 1,
    );
    Data.moves['teste_weak'] = weakMove;
    addTearDown(() => Data.moves.remove('teste_weak'));
    final p = Creature.create('bulbasaur', 1)
      ..moves = [MoveSlot('teste_weak', 10)];
    final s = GameState.newGame()..team.add(p);
    final b = Battle(
      playerTeam: s.team,
      enemyTeam: [Creature.create('squirtle', 100)],
      state: s,
      rng: _NoCritRandom(),
    );
    b.start();
    final ev = b.fight(0);
    final hit =
        ev.firstWhere((e) => e.kind == EvKind.hp && e.side == Side.enemy);
    expect(hit.value, 1);
  });

  test('estágio para em +6 com mensagem', () {
    final p = Creature.create('bulbasaur', 100)
      ..moves = [MoveSlot('agility', Data.moves['agility']!.pp)];
    final b = _battle([p], enemyLevel: 1, enemyId: 'caterpie', seed: 5);
    b.start();
    late List<BattleEvent> ev;
    for (var i = 0; i < 4; i++) {
      ev = b.fight(0);
    }
    expect(b.stage(Side.player, StatKind.speed), 6);
    expect(
        ev.any((e) =>
            e.kind == EvKind.msg && e.text.contains('não pode mudar mais')),
        isTrue);
  });

  test('não dá para fugir de batalha de treinador', () {
    final s = GameState.newGame()..team.add(Creature.create('bulbasaur', 20));
    final b = Battle(
      playerTeam: s.team,
      enemyTeam: [Creature.create('caterpie', 5)],
      state: s,
      isTrainer: true,
      trainerName: 'Davi',
      rng: _NoCritRandom(),
    );
    final ev = b.run();
    expect(b.over, isFalse);
    expect(
        ev.any((e) =>
            e.kind == EvKind.msg && e.text.contains('Não dá para fugir')),
        isTrue);
  });

  test('estágios resetam ao trocar de criatura', () {
    final a = Creature.create('bulbasaur', 50)
      ..moves = [MoveSlot('agility', Data.moves['agility']!.pp)];
    final d = Creature.create('squirtle', 50);
    final b = _battle([a, d], enemyLevel: 50, enemyId: 'caterpie', seed: 7);
    b.start();
    b.fight(0);
    expect(b.stage(Side.player, StatKind.speed), 2);
    b.forceSwitch(1);
    expect(b.stage(Side.player, StatKind.speed), 0);
  });

  test('golpe de dano com statStage target=self sobe o atributo de quem usou',
      () {
    const boost = Move(
      id: 'teste_self_boost',
      name: 'Teste',
      type: ElementType.psychic,
      category: MoveCategory.special,
      power: 40,
      accuracy: 100,
      pp: 10,
      anim: 'psychic',
      effects: [
        MoveEffect('statStage',
            {'stat': 'special', 'delta': 1, 'target': 'self', 'chance': 100})
      ],
      stat: StatKind.special,
      statDelta: 1,
      targetSelf: true,
    );
    Data.moves[boost.id] = boost;
    addTearDown(() => Data.moves.remove(boost.id));
    final p = Creature.create('bulbasaur', 50)
      ..moves = [MoveSlot(boost.id, 10)];
    final s = GameState.newGame()..team.add(p);
    final b = Battle(
      playerTeam: s.team,
      enemyTeam: [Creature.create('squirtle', 50)],
      state: s,
      rng: _NoCritRandom(),
    );
    b.start();
    b.fight(0);
    expect(b.enemy.fainted, isFalse);
    expect(b.stage(Side.player, StatKind.special), 1);
    expect(b.stage(Side.enemy, StatKind.special), 0);
  });
}
