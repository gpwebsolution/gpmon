import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('tabela de tipos', () {
    expect(typeMultiplier(ElementType.fire, ElementType.grass), 2.0);
    expect(typeMultiplier(ElementType.fire, ElementType.water), 0.5);
    expect(typeMultiplier(ElementType.water, ElementType.fire), 2.0);
    expect(typeMultiplier(ElementType.grass, ElementType.water), 2.0);
    expect(typeMultiplier(ElementType.normal, ElementType.fire), 1.0);
  });

  test('batalha termina e gera evento de fim', () {
    final s = GameState.newGame();
    s.team.add(Creature.create('bulbasaur', 30));
    final b = Battle(
      playerTeam: s.team,
      enemyTeam: [Creature.create('caterpie', 3)],
      state: s,
      rng: Random(1),
    );
    b.start();
    var guard = 0;
    BattleResult? res;
    while (!b.over && guard++ < 50) {
      for (final e in b.fight(0)) {
        if (e.kind == EvKind.end) res = e.result;
      }
    }
    expect(res, BattleResult.win);
  });

  test('salvar e carregar estado em JSON', () {
    final s = GameState.newGame()..team.add(Creature.create('squirtle', 7));
    final r = GameState.fromJson(s.toJson());
    expect(r.team.first.speciesId, 'squirtle');
    expect(r.team.first.level, 7);
    expect(r.items['potion'], 3);
  });

  test('evolução por nível', () {
    final s = GameState.newGame();
    final c = Creature.create('bulbasaur', 15)
      ..xp = Data.xpForLevel(16, Growth.mediumSlow) - 1;
    s.team.add(c);
    final foe = Creature.create('caterpie', 5)..hp = 1;
    final b =
        Battle(playerTeam: s.team, enemyTeam: [foe], state: s, rng: Random(2));
    var guard = 0;
    while (!b.over && guard++ < 20) {
      b.fight(0);
    }
    expect(c.speciesId, 'ivysaur');
  });
}
