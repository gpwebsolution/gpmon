import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/world/encounters.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
  });

  GameState withLead(int level) =>
      GameState.newGame()..team = [Creature.create('brasito', level)];

  test('tabelas de terreno usam os 12 slots FireRed (soma 100)', () {
    expect(fireRedSlotWeights, [20, 20, 10, 10, 10, 10, 5, 5, 4, 4, 1, 1]);
    final ids = [
      'route1',
      'route2',
      'route3',
      'sea_route',
      'cave1',
      'surf_route2',
      'surf_route3',
      'fish_sea',
      'rare_route1',
      'rare_route2',
      'rare_route3',
    ];
    for (final id in ids) {
      final table = Data.encounters[id]!;
      expect(table.slots.length, 12, reason: id);
      expect([for (final s in table.slots) s.weight], fireRedSlotWeights,
          reason: id);
      expect(table.totalWeight, 100, reason: id);
    }
  });

  test('método do encontro depende do tile pisado', () {
    expect(
      encounterMethodFor(
          tallGrass: true, water: false, surfUnlocked: false, cave: false),
      EncounterMethod.grass,
    );
    expect(
      encounterMethodFor(
          tallGrass: false, water: true, surfUnlocked: false, cave: false),
      isNull,
    );
    expect(
      encounterMethodFor(
          tallGrass: false, water: true, surfUnlocked: true, cave: false),
      EncounterMethod.surf,
    );
    expect(
      encounterMethodFor(
          tallGrass: false, water: false, surfUnlocked: false, cave: true),
      EncounterMethod.cave,
    );
    expect(
      encounterMethodFor(
          tallGrass: false, water: false, surfUnlocked: false, cave: false),
      isNull,
    );
  });

  test('mapas configuram tabela própria por ambiente', () {
    final sea = Maps.get('sea_route');
    expect(encounterTableIdFor(sea, EncounterMethod.surf), 'sea_route');
    expect(encounterTableIdFor(sea, EncounterMethod.fishing), 'fish_sea');
    expect(Maps.get('route2').surfEncounterId, 'surf_route2');
    expect(Maps.get('route3').surfEncounterId, 'surf_route3');
    expect(Maps.get('cave1').caveEncounterId, 'cave1');
    expect(Data.encounters['fish_sea'], isNotNull);
  });

  test('repelente consome o item e bloqueia níveis abaixo do líder', () {
    final s = withLead(10);
    s.addItem('repel', 1);
    expect(s.repelActive, isFalse);
    expect(s.applyRepel('repel'), 100);
    expect(s.itemCount('repel'), 0);
    expect(s.repelActive, isTrue);
    expect(s.repelBlocks(9), isTrue);
    expect(s.repelBlocks(10), isFalse);
    for (var i = 0; i < 100; i++) {
      s.tickRepel();
    }
    expect(s.repelActive, isFalse);
  });

  test('sem item não ativa repelente', () {
    final s = withLead(10);
    expect(s.applyRepel('super_repel'), 0);
    expect(s.repelActive, isFalse);
  });

  test('passos de repelente persistem no save', () {
    final s = withLead(10);
    s.addItem('max_repel', 1);
    expect(s.applyRepel('max_repel'), 250);
    final back = GameState.fromJson(s.toJson());
    expect(back.repelSteps, 250);
    expect(back.repelActive, isTrue);
  });

  test('startWild respeita o repelente e libera nível igual/acima', () async {
    final c = GameController();
    addTearDown(c.dispose);
    c.state = withLead(60)..addItem('repel', 1);
    c.state.applyRepel('repel');
    Data.encounters['test_low'] = const EncounterTable(
      id: 'test_low',
      rate: 1,
      slots: [
        EncounterSlot(species: 'folhinha', minLevel: 2, maxLevel: 2, weight: 1),
      ],
    );
    Data.encounters['test_high'] = const EncounterTable(
      id: 'test_high',
      rate: 1,
      slots: [
        EncounterSlot(
            species: 'folhinha', minLevel: 70, maxLevel: 70, weight: 1),
      ],
    );
    addTearDown(() {
      Data.encounters.remove('test_low');
      Data.encounters.remove('test_high');
    });

    c.startWild(Maps.get('route1'), tableId: 'test_low');
    await Future<void>.delayed(Duration.zero);
    expect(c.battle, isNull);

    c.startWild(Maps.get('route1'), tableId: 'test_high');
    await Future<void>.delayed(Duration.zero);
    expect(c.battle, isNotNull);
    expect(c.battle!.enemyTeam.first.level, 70);
  });
}
