import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';

/// RNG seguro para os testes: rolagens de 256 evitam crítico, dano fixo e
/// sorteio de desempate controlável.
class _SafeRandom implements Random {
  _SafeRandom({List<int>? rolls256, this.tieIndex})
      : _rolls256 = List<int>.of(rolls256 ?? const []);

  final List<int> _rolls256;
  final int? tieIndex;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) {
    if (max == 256) {
      if (_rolls256.isNotEmpty) return _rolls256.removeAt(0);
      return 200;
    }
    if (max == 39) return 10;
    if (max == 2 && tieIndex != null) return tieIndex!;
    return max ~/ 2;
  }
}

Creature _player() => Creature.create('bulbasaur', 100)
  ..moves = [MoveSlot('splash', Data.moves['splash']!.pp)];

Creature _enemy(String id, int level, List<String> moves) =>
    Creature.create(id, level)
      ..moves = [
        for (final m in moves) MoveSlot(m, Data.moves[m]!.pp),
      ];

Battle _battle({
  required List<Creature> enemies,
  required String routine,
  required int uses,
  List<int> mods = const [],
  Random? rng,
  Creature? player,
}) {
  final p = player ?? _player();
  final s = GameState.newGame()..team.add(p);
  return Battle(
    playerTeam: s.team,
    enemyTeam: enemies,
    state: s,
    isTrainer: true,
    trainerName: 'TREINADOR',
    trainerClass: 'teste',
    aiRoutine: routine,
    aiUses: uses,
    moveChoiceMods: mods,
    rng: rng ?? _SafeRandom(),
  );
}

Iterable<BattleEvent> _enemyMoves(List<BattleEvent> ev) =>
    ev.where((e) => e.kind == EvKind.useMove && e.side == Side.enemy);

Iterable<String> _messages(List<BattleEvent> ev) =>
    ev.where((e) => e.kind == EvKind.msg).map((e) => e.text);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('TrainerDef carrega rotina, usos e modificações de IA do Red', () {
    final brock =
        Data.trainers.values.firstWhere((t) => t.trainerClass == 'brock');
    expect(brock.aiRoutine, 'BrockAI');
    expect(brock.aiUses, greaterThanOrEqualTo(1));
    expect(brock.moveChoiceMods, isNotEmpty);
    expect(Data.moves['ember']!.effectCode, 0x04);
  });

  test('modificação 1 desencoraja golpe de status contra alvo já afetado',
      () async {
    final p = _player()..status = Status.burn;
    final foe = _enemy('rattata', 5, ['sing', 'tackle']);
    final s = GameState.newGame()..team.add(p);
    final b = Battle(
      playerTeam: s.team,
      enemyTeam: [foe],
      state: s,
      isTrainer: true,
      trainerName: 'TREINADOR',
      aiRoutine: 'GenericAI',
      aiUses: 3,
      moveChoiceMods: const [1],
      rng: _SafeRandom(),
    );
    b.start();
    final ev = b.fight(0);
    final move = _enemyMoves(ev).single;
    expect(move.moveId, 'tackle');
  });

  test('modificação 2 age depois do primeiro golpe inimigo', () async {
    final foe = _enemy('rattata', 5, ['tackle', 'growl']);
    final b = _battle(
      enemies: [foe],
      routine: 'GenericAI',
      uses: 5,
      mods: const [2],
      rng: _SafeRandom(tieIndex: 0),
    );
    b.start();
    expect(_enemyMoves(b.fight(0)).single.moveId, 'tackle');
    expect(_enemyMoves(b.fight(0)).single.moveId, 'growl');
  });

  test('Brock usa Full Heal em si mesmo, gasta um uso e depois ataca',
      () async {
    final foe = _enemy('onix', 50, ['tackle'])..status = Status.poison;
    final b = _battle(
      enemies: [foe],
      routine: 'BrockAI',
      uses: 1,
      rng: _SafeRandom(rolls256: [0]),
    );
    b.start();
    final ev = b.fight(0);
    expect(foe.status, Status.none);
    expect(_enemyMoves(ev), isEmpty);
    expect(
      _messages(ev).any((t) => t.contains(Data.items['full_heal']!.name)),
      isTrue,
    );
    expect(
      ev.any((e) =>
          e.kind == EvKind.statusChange &&
          e.side == Side.enemy &&
          e.status == Status.none),
      isTrue,
    );

    foe.status = Status.poison;
    final ev2 = b.fight(0);
    expect(_enemyMoves(ev2).single.moveId, 'tackle');
    expect(
      _messages(ev2).any((t) => t.contains(Data.items['full_heal']!.name)),
      isFalse,
    );
  });

  test('Rival3 usa Full Restore abaixo de 1/5 e cura status', () async {
    final foe = _enemy('rattata', 10, ['tackle'])..status = Status.burn;
    foe.hp = _lowHp(foe);
    final b = _battle(
      enemies: [foe],
      routine: 'Rival3AI',
      uses: 1,
      rng: _SafeRandom(rolls256: [0, 0]),
    );
    b.start();
    final ev = b.fight(0);
    expect(foe.hp, foe.maxHp);
    expect(foe.status, Status.none);
    expect(_enemyMoves(ev), isEmpty);
    expect(
      _messages(ev).any((t) => t.contains(Data.items['full_restore']!.name)),
      isTrue,
    );
    expect(
      ev.any((e) =>
          e.kind == EvKind.hp &&
          e.side == Side.enemy &&
          e.value < 0 &&
          e.hp == foe.maxHp),
      isTrue,
    );
  });

  test('Misty usa X Defend, respeita aiUses e depois usa o golpe', () async {
    final foe = _enemy('squirtle', 10, ['tackle']);
    final b = _battle(
      enemies: [foe],
      routine: 'MistyAI',
      uses: 2,
      rng: _SafeRandom(rolls256: [0, 0, 0, 0]),
    );
    b.start();
    final ev1 = b.fight(0);
    expect(b.stage(Side.enemy, StatKind.defense), 1);
    expect(_enemyMoves(ev1), isEmpty);
    expect(
      _messages(ev1).any((t) => t.contains(Data.items['x_defend']!.name)),
      isTrue,
    );

    final ev2 = b.fight(0);
    expect(b.stage(Side.enemy, StatKind.defense), 2);
    expect(_enemyMoves(ev2), isEmpty);

    final ev3 = b.fight(0);
    expect(_enemyMoves(ev3).single.moveId, 'tackle');
  });

  test('Giovanni usa Guard Spec e ativa mist no lado inimigo', () async {
    final foe = _enemy('rhyhorn', 30, ['tackle']);
    final b = _battle(
      enemies: [foe],
      routine: 'GiovanniAI',
      uses: 2,
      rng: _SafeRandom(rolls256: [0, 0]),
    );
    b.start();
    final ev = b.fight(0);
    expect(b.hasMist(Side.enemy), isTrue);
    expect(_enemyMoves(ev), isEmpty);
    expect(
      _messages(ev).any((t) => t.contains(Data.items['guard_spec']!.name)),
      isTrue,
    );
  });

  test('Juggler troca para o primeiro Pokémon saudável da equipe', () async {
    final first = _enemy('rattata', 10, ['tackle']);
    final second = _enemy('pidgey', 10, ['tackle']);
    final b = _battle(
      enemies: [first, second],
      routine: 'JugglerAI',
      uses: 2,
      rng: _SafeRandom(rolls256: [0, 0]),
    );
    b.start();
    final ev = b.fight(0);
    expect(b.enemyIdx, 1);
    expect(b.enemy.speciesId, 'pidgey');
    expect(_enemyMoves(ev), isEmpty);
    expect(
      ev.any((e) => e.kind == EvKind.recall && e.side == Side.enemy),
      isTrue,
    );
    expect(
      ev.any((e) => e.kind == EvKind.sendOut && e.side == Side.enemy),
      isTrue,
    );
  });

  test('IA recarrega aiUses depois que o inimigo desmaia e outro entra',
      () async {
    final p = Creature.create('bulbasaur', 100)
      ..moves = [
        MoveSlot('splash', Data.moves['splash']!.pp),
        MoveSlot('tackle', Data.moves['tackle']!.pp),
      ];
    final first = _enemy('rattata', 5, ['tackle'])..hp = 1;
    final second = _enemy('pidgey', 5, ['tackle']);
    final b = _battle(
      enemies: [first, second],
      routine: 'MistyAI',
      uses: 1,
      rng: _SafeRandom(rolls256: [0, 0, 0, 0, 0, 0]),
      player: p,
    );
    b.start();

    final ev1 = b.fight(0);
    expect(b.stage(Side.enemy, StatKind.defense), 1);
    expect(_enemyMoves(ev1), isEmpty);

    final ev2 = b.fight(1);
    expect(first.fainted, isTrue);
    expect(b.enemyIdx, 1);
    expect(ev2.any((e) => e.kind == EvKind.sendOut && e.side == Side.enemy),
        isTrue);

    final ev3 = b.fight(0);
    expect(b.enemyIdx, 1);
    expect(b.stage(Side.enemy, StatKind.defense), 1);
    expect(_enemyMoves(ev3), isEmpty);
  });

  test('camada 2 da IA zera ao substituir inimigo desmaiado', () async {
    final p = Creature.create('snorlax', 100)
      ..moves = [
        MoveSlot('splash', Data.moves['splash']!.pp),
        MoveSlot('tackle', Data.moves['tackle']!.pp),
      ];
    final first = _enemy('electrode', 100, ['splash'])..hp = 1;
    final second = _enemy('pidgey', 100, ['growl', 'tackle']);
    final b = _battle(
      enemies: [first, second],
      routine: 'GenericAI',
      uses: 1,
      mods: const [2],
      rng: _SafeRandom(),
      player: p,
    );
    b.start();

    final ev1 = b.fight(1);
    expect(first.fainted, isTrue);
    expect(b.enemyIdx, 1);
    expect(ev1.any((e) => e.kind == EvKind.useMove && e.side == Side.enemy),
        isTrue);

    final ev2 = b.fight(0);
    expect(_enemyMoves(ev2).single.moveId, 'tackle');
  });

  test('fallback legado troca antes do golpe do jogador', () async {
    final p = Creature.create('bulbasaur', 5)
      ..moves = [MoveSlot('tackle', Data.moves['tackle']!.pp)];
    final frozen = _enemy('caterpie', 20, ['tackle'])..status = Status.freeze;
    final bench = _enemy('squirtle', 20, ['tackle']);
    final b = _battle(
      enemies: [frozen, bench],
      routine: '',
      uses: 0,
      rng: _SafeRandom(),
      player: p,
    );
    b.start();

    final ev = b.fight(0);
    expect(b.enemyIdx, 1);
    expect(frozen.hp, frozen.maxHp);
    expect(bench.hp, lessThan(bench.maxHp));
    final recall =
        ev.indexWhere((e) => e.kind == EvKind.recall && e.side == Side.enemy);
    final attack =
        ev.indexWhere((e) => e.kind == EvKind.useMove && e.side == Side.player);
    expect(recall, greaterThanOrEqualTo(0));
    expect(recall, lessThan(attack));
  });

  test('batalha sem metadados de IA mantém a heurística legada', () async {
    final foe = _enemy('rattata', 10, ['tackle']);
    final b = _battle(
      enemies: [foe],
      routine: '',
      uses: 0,
      rng: _SafeRandom(),
    );
    b.start();
    final ev = b.fight(0);
    expect(_enemyMoves(ev).single.moveId, 'tackle');
  });
}

int _lowHp(Creature c) => max(1, c.maxHp ~/ 10);
