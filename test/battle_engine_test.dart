import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';

Battle _battle(
  List<Creature> team, {
  int enemyLevel = 20,
  String enemyId = 'folhinha',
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
    final low = Creature.create('brasito', 50)
      ..dvAtk = 0
      ..dvHp = 8
      ..evAtk = 0
      ..evHp = 0;
    final high = Creature.create('brasito', 50)
      ..dvAtk = 15
      ..dvHp = 8
      ..evAtk = 0
      ..evHp = 0;
    expect(high.attack, greaterThan(low.attack));
    expect(high.maxHp, equals(low.maxHp));
  });

  test('status e DVs persistem no JSON', () {
    final c = Creature.create('gotinha', 9)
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
    final p = Creature.create('brasito', 20)
      ..moves = [MoveSlot('brasa', Data.moves['brasa']!.pp)];
    final b = _battle([p], enemyLevel: 20, enemyId: 'folhinha', seed: 21);
    b.start();
    final ev = b.fight(0);
    final say =
        ev.indexWhere((e) => e.kind == EvKind.msg && e.text.contains('usou'));
    final use = ev.indexWhere((e) => e.kind == EvKind.useMove);
    expect(say, greaterThanOrEqualTo(0));
    expect(use, greaterThan(say));
    expect(ev[use].moveId, 'brasa');
  });

  test('efetividade vem depois da barra de HP', () {
    final p = Creature.create('brasito', 50)
      ..moves = [MoveSlot('brasa', Data.moves['brasa']!.pp)];
    final b = _battle([p], enemyLevel: 5, enemyId: 'folhinha', seed: 23);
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
    final p = Creature.create('brasito', 50)
      ..moves = [MoveSlot('agilidade', Data.moves['agilidade']!.pp)];
    final b = _battle([p], enemyLevel: 50, seed: 29);
    b.enemy.status = Status.poison;
    b.start();
    final ev = b.fight(0);
    final tick = ev.indexWhere((e) => e.kind == EvKind.statusTick);
    final hp = ev.indexWhere((e) => e.kind == EvKind.hp);
    expect(tick, greaterThanOrEqualTo(0));
    expect(hp, greaterThan(tick));
  });

  test('golpe de prioridade age antes de inimigo mais rápido', () {
    final p = Creature.create('brasito', 5)
      ..moves = [MoveSlot('rapido', Data.moves['rapido']!.pp)];
    final b = _battle([p], enemyLevel: 40, enemyId: 'gotinha', seed: 3);
    b.start();
    final ev = b.fight(0);
    final firstMove = ev.firstWhere((e) => e.kind == EvKind.useMove);
    expect(firstMove.side, Side.player);
  });

  test('golpe múltiplo atinge pelo menos duas vezes', () {
    final p = Creature.create('brasito', 50)
      ..moves = [MoveSlot('furia', Data.moves['furia']!.pp)];
    final b = _battle([p], enemyLevel: 50, enemyId: 'gotinha', seed: 7);
    b.start();
    final ev = b.fight(0);
    final hits =
        ev.where((e) => e.kind == EvKind.hp && e.side == Side.enemy).length;
    expect(hits, greaterThanOrEqualTo(2));
  });

  test('golpe de atributo altera estágio', () {
    final p = Creature.create('brasito', 50)
      ..moves = [MoveSlot('agilidade', Data.moves['agilidade']!.pp)];
    final b = _battle([p], enemyLevel: 50, seed: 5);
    b.start();
    final ev = b.fight(0);
    final change = ev.firstWhere((e) => e.kind == EvKind.statChange);
    expect(change.side, Side.player);
    expect(change.stat, StatKind.speed);
    expect(change.value, 2);
  });

  test('veneno causa dano no fim do turno', () {
    final p = Creature.create('brasito', 50)
      ..moves = [MoveSlot('agilidade', Data.moves['agilidade']!.pp)];
    final b = _battle([p], enemyLevel: 50, seed: 9);
    b.enemy.status = Status.poison;
    final before = b.enemy.hp;
    b.start();
    b.fight(0);
    expect(b.enemy.hp, lessThan(before));
    expect(b.enemy.status, Status.poison);
  });

  test('recuo fere o usuário', () {
    final p = Creature.create('brasito', 50)
      ..moves = [MoveSlot('impulso', Data.moves['impulso']!.pp)];
    final b = _battle([p], enemyLevel: 50, enemyId: 'gotinha', seed: 11);
    final before = p.hp;
    b.start();
    b.fight(0);
    expect(p.hp, lessThan(before));
  });

  test('dreno recupera HP do usuário', () {
    final p = Creature.create('folhinha', 50)
      ..hp = 10
      ..moves = [MoveSlot('absorver', Data.moves['absorver']!.pp)];
    final b = _battle([p], enemyLevel: 5, enemyId: 'gotinha', seed: 13);
    final before = p.hp;
    b.start();
    b.fight(0);
    expect(p.hp, greaterThan(before));
  });

  test('XP é dividido entre participantes', () {
    final a = Creature.create('brasito', 40);
    final d = Creature.create('gotinha', 40);
    final b = _battle([a, d], enemyLevel: 3, enemyId: 'folhinha', seed: 17);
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

  test('captura bloqueada em batalha de treinador', () {
    final s = GameState.newGame()..team.add(Creature.create('brasito', 20));
    final b = Battle(
      playerTeam: s.team,
      enemyTeam: [Creature.create('folhinha', 5)],
      state: s,
      isTrainer: true,
      trainerName: 'Davi',
      rng: Random(3),
    );
    final ev = b.useBall();
    expect(ev.first.text, contains('outro treinador'));
    expect(s.itemCount('ball'), 5);
  });
}
