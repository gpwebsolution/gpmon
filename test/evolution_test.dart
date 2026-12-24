import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';

class _NoCritRandom implements Random {
  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) {
    if (max == 256) return 200;
    if (max == 39) return 10;
    return max ~/ 2;
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('evolui por nível ao vencer e emite o evento de evolução', () {
    final c = Creature.create('bulbasaur', 15)
      ..xp = Data.xpForLevel(16, Growth.mediumSlow) - 1
      ..moves = [MoveSlot('tackle', Data.moves['tackle']!.pp)];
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

    expect(c.level, 16);
    expect(c.speciesId, 'ivysaur');
    expect(c.name, 'IVYSAUR');
    expect(ev.any((e) => e.kind == EvKind.evolve), isTrue);
    expect(ev.any((e) => e.kind == EvKind.msg && e.text.contains('evoluiu')),
        isTrue);
  });

  test('não evolui abaixo do nível e evolui só uma vez', () {
    final c = Creature.create('bulbasaur', 14)
      ..xp = Data.xpForLevel(15, Growth.mediumSlow)
      ..moves = [MoveSlot('tackle', Data.moves['tackle']!.pp)];
    final s = GameState.newGame()..team.add(c);
    final b = Battle(
      playerTeam: s.team,
      enemyTeam: [Creature.create('caterpie', 1)..hp = 1],
      state: s,
      rng: _NoCritRandom(),
    );
    b.start();
    b.fight(0);
    expect(c.speciesId, 'bulbasaur');

    c.xp = Data.xpForLevel(17, Growth.mediumSlow);
    final b2 = Battle(
      playerTeam: s.team,
      enemyTeam: [Creature.create('caterpie', 1)..hp = 1],
      state: s,
      rng: _NoCritRandom(),
    );
    b2.start();
    final ev = b2.fight(0);
    expect(c.speciesId, 'ivysaur');
    expect(ev.where((e) => e.kind == EvKind.evolve).length, 1);
  });
}
