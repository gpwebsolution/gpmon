import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
  });

  test('encontros raros só liberam após a flag champion', () {
    final rare = Data.encounters['rare_route1']!;
    expect(rare.requiresFlag, 'champion');
    expect(rare.unlockedBy({}), isFalse);
    expect(rare.unlockedBy({'intro'}), isFalse);
    expect(rare.unlockedBy({'champion'}), isTrue);
    for (final slot in rare.slots) {
      expect(Data.species.containsKey(slot.species), isTrue,
          reason: slot.species);
    }
  });

  test('rotas têm tabelas raras configuradas', () {
    expect(Maps.all['route1']!.rareEncounterId, 'rare_route1');
    expect(Maps.all['route2']!.rareEncounterId, 'rare_route2');
    for (final id in ['rare_route1', 'rare_route2']) {
      final table = Data.encounters[id]!;
      expect(table.slots, isNotEmpty, reason: id);
      expect(table.rate, greaterThan(0), reason: id);
      expect(table.requiresFlag, 'champion', reason: id);
    }
  });

  test('encontros normais continuam sempre liberados', () {
    expect(Data.encounters['route1']!.unlockedBy({}), isTrue);
    expect(Data.encounters['route2']!.unlockedBy({}), isTrue);
  });

  test('raridade por espécie é válida e marca as formas finais', () {
    for (final sp in Data.species.values) {
      expect(Rarity.values, contains(sp.rarity), reason: sp.id);
    }
    expect(Data.species['brasito']!.rarity, Rarity.common);
    expect(Data.species['chamarao']!.rarity, Rarity.uncommon);
    expect(Data.species['vulcarao']!.rarity, Rarity.rare);
    expect(Data.species['vulcarao']!.isRare, isTrue);
    expect(Data.species.values.where((s) => s.isRare).length, 8);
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
