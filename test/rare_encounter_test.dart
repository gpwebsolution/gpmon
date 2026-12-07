import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
  });

  test('encontros raros só liberam após a flag champion e as insígnias', () {
    final rare = Data.encounters['rare_route1']!;
    expect(rare.requiresFlag, 'champion');
    expect(rare.requiresBadges, 2);
    expect(rare.unlockedBy({}), isFalse);
    expect(rare.unlockedBy({'intro'}), isFalse);
    expect(rare.unlockedBy({'champion'}), isFalse);
    expect(rare.unlockedBy({'champion'}, badges: 1), isFalse);
    expect(rare.unlockedBy({}, badges: 2), isFalse);
    expect(rare.unlockedBy({'champion'}, badges: 2), isTrue);
    for (final slot in rare.slots) {
      expect(Data.species.containsKey(slot.species), isTrue,
          reason: slot.species);
    }
  });

  test('requiresBadges bloqueia antes do requisito e libera depois', () {
    const table = EncounterTable(
      id: 'teste',
      rate: 10,
      slots: [
        EncounterSlot(species: 'brasito', minLevel: 1, maxLevel: 1, weight: 1)
      ],
      requiresBadges: 3,
    );
    expect(table.unlockedBy({}, badges: 2), isFalse);
    expect(table.unlockedBy({}, badges: 3), isTrue);
    expect(table.unlockedBy({}, badges: 8), isTrue);
  });

  test('toda tabela tem soma de pesos > 0 e espécies válidas', () {
    for (final table in Data.encounters.values) {
      if (table.slots.isEmpty) continue;
      expect(table.totalWeight, greaterThan(0), reason: table.id);
      for (final slot in table.slots) {
        expect(slot.weight, greaterThan(0), reason: table.id);
        expect(slot.minLevel, lessThanOrEqualTo(slot.maxLevel),
            reason: table.id);
        expect(Data.species.containsKey(slot.species), isTrue,
            reason: '${table.id}:${slot.species}');
      }
    }
  });

  test('peso base decresce conforme a raridade', () {
    expect(Rarity.common.baseWeight, greaterThan(Rarity.uncommon.baseWeight));
    expect(Rarity.uncommon.baseWeight, greaterThan(Rarity.rare.baseWeight));
    expect(Rarity.rare.baseWeight, greaterThan(Rarity.legendary.baseWeight));
    expect(Rarity.legendary.baseWeight, greaterThan(0));
  });

  test('rotas têm tabelas raras configuradas', () {
    expect(Maps.all['route1']!.rareEncounterId, 'rare_route1');
    expect(Maps.all['route2']!.rareEncounterId, 'rare_route2');
    expect(Maps.all['route3']!.rareEncounterId, 'rare_route3');
    for (final id in ['rare_route1', 'rare_route2', 'rare_route3']) {
      final table = Data.encounters[id]!;
      expect(table.slots, isNotEmpty, reason: id);
      expect(table.rate, greaterThan(0), reason: id);
      expect(table.requiresFlag, 'champion', reason: id);
    }
  });

  test('encontros normais continuam sempre liberados', () {
    expect(Data.encounters['route1']!.unlockedBy({}), isTrue);
    expect(Data.encounters['route2']!.unlockedBy({}), isTrue);
    expect(Data.encounters['route3']!.unlockedBy({}), isTrue);
  });

  test('raridade por espécie é válida e marca as formas finais', () {
    for (final sp in Data.species.values) {
      expect(Rarity.values, contains(sp.rarity), reason: sp.id);
    }
    expect(Data.species['brasito']!.rarity, Rarity.common);
    expect(Data.species['chamarao']!.rarity, Rarity.uncommon);
    expect(Data.species['vulcarao']!.rarity, Rarity.rare);
    expect(Data.species['vulcarao']!.isRare, isTrue);
    expect(Data.species.values.where((s) => s.isRare).length,
        greaterThanOrEqualTo(8));
  });

  test('lendário existe e só aparece na tabela rara pós-campeão', () {
    final d = Data.species['dracoluz']!;
    expect(d.rarity, Rarity.legendary);
    expect(d.isRare, isTrue);
    final rare = Data.encounters['rare_route2']!;
    expect(rare.requiresFlag, 'champion');
    expect(rare.slots.any((s) => s.species == 'dracoluz'), isTrue);
    expect(Data.encounters['route2']!.slots.any((s) => s.species == 'dracoluz'),
        isFalse);
  });
}
