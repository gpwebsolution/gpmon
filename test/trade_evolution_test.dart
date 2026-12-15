import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/evolution_logic.dart';
import 'package:gpmon/game/models.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load(gen1: true);
  });

  test('Cabo Link é item-chave reutilizável do single-player (D15)', () {
    final item = Data.items['link_cable'];
    expect(item, isNotNull);
    expect(item!.isLinkCable, isTrue);
    expect(item.isKey, isTrue);
    expect(item.isStone, isFalse);
  });

  test('as quatro espécies de troca declaram evolução por trade', () {
    const pairs = {
      'kadabra': 'alakazam',
      'machoke': 'machamp',
      'graveler': 'golem',
      'haunter': 'gengar',
    };
    for (final entry in pairs.entries) {
      final evo = Data.species[entry.key]!.tradeEvolution;
      expect(evo, isNotNull, reason: entry.key);
      expect(evo!.to, entry.value, reason: entry.key);
      expect(Data.species.containsKey(evo.to), isTrue);
    }
  });

  test('Cabo Link evolui Kadabra preservando a fração de HP', () {
    final c = Creature.create('kadabra', 25);
    c.hp = (c.maxHp / 2).ceil();
    final beforeMax = c.maxHp;
    final beforeHp = c.hp;

    final r = EvolutionLogic.useStone(c, 'link_cable');

    expect(r.evolved, isTrue);
    expect(c.speciesId, 'alakazam');
    expect(c.hp, beforeHp + (c.maxHp - beforeMax));
    expect(r.message, contains('evoluiu'));
  });

  test('Cabo Link não reage em quem não evolui por troca', () {
    final c = Creature.create('bulbasaur', 20);
    final r = EvolutionLogic.useStone(c, 'link_cable');
    expect(r.evolved, isFalse);
    expect(c.speciesId, 'bulbasaur');
    expect(r.message, contains('não reagiu'));
  });

  test('novo jogo Gen 1 começa com o Cabo Link', () {
    final state = GameState.newGen1Game();
    expect(state.items['link_cable'], greaterThanOrEqualTo(1));
  });

  test('item que não é de evolução é recusado', () {
    final c = Creature.create('kadabra', 25);
    final r = EvolutionLogic.useStone(c, 'potion');
    expect(r.evolved, isFalse);
    expect(r.message, isNot(contains('evoluiu')));
  });
}
