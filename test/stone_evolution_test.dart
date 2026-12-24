import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/evolution_logic.dart';
import 'package:gpmon/game/models.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('pedra correta evolui a espécie e preserva a fração de HP', () {
    final c = Creature.create('growlithe', 20);
    c.hp = (c.maxHp / 2).ceil();
    final beforeMax = c.maxHp;
    final beforeHp = c.hp;

    final r = EvolutionLogic.useStone(c, 'fire_stone');

    expect(r.evolved, isTrue);
    expect(c.speciesId, 'arcanine');
    expect(c.name, 'ARCANINE');
    expect(c.maxHp, greaterThan(beforeMax));
    expect(c.hp, beforeHp + (c.maxHp - beforeMax));
    expect(r.message, contains('evoluiu'));
  });

  test('pedra errada não evolui nem muda a criatura', () {
    final c = Creature.create('growlithe', 20);
    final r = EvolutionLogic.useStone(c, 'water_stone');
    expect(r.evolved, isFalse);
    expect(c.speciesId, 'growlithe');
    expect(r.message, contains('não reagiu'));
  });

  test('cada pedra tem ao menos uma espécie que reage', () {
    final pairs = {
      'fire_stone': 'growlithe',
      'water_stone': 'poliwhirl',
      'leaf_stone': 'gloom',
    };
    for (final entry in pairs.entries) {
      final sp = Data.species[entry.value]!;
      final evo = sp.stoneEvolutionFor(entry.key);
      expect(evo, isNotNull, reason: '${entry.value} + ${entry.key}');
      expect(Data.species.containsKey(evo!.to), isTrue);
    }
  });

  test('evolução por pedra não dispara como evolução por nível', () {
    final sp = Data.species['growlithe']!;
    expect(sp.evolvesTo, isNull);
    expect(sp.levelEvolution, isNull);
    expect(sp.stoneEvolutionFor('fire_stone'), isNotNull);
  });
}
