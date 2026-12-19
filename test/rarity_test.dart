import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/dex_sources.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(Data.load);

  test('rarity.json traz as 151 espécies e contagens esperadas', () {
    expect(Data.rarityInfo, hasLength(151));
    expect(Data.rarityInfo.keys.toSet(), Data.species.keys.toSet());
    final counts = <Rarity, int>{};
    for (final slug in Data.species.keys) {
      final sp = Data.species[slug]!;
      final info = Data.rarityFor(slug)!;
      expect(sp.rarity, info.rarity, reason: slug);
      expect(info.sources, isNotEmpty, reason: slug);
      counts.update(info.rarity, (v) => v + 1, ifAbsent: () => 1);
    }
    expect(counts[Rarity.common], 89);
    expect(counts[Rarity.uncommon], 23);
    expect(counts[Rarity.rare], 34);
    expect(counts[Rarity.legendary], 5);
  });

  test('classificação de raridade usa chance e fontes reais', () {
    expect(Data.species['pidgey']!.rarity, Rarity.common);
    expect(Data.species['electabuzz']!.rarity, Rarity.uncommon);
    expect(Data.rarityFor('electabuzz')!.maxChance, closeTo(14 / 256, 1e-6));
    expect(Data.species['scyther']!.rarity, Rarity.rare);
    expect(Data.species['pinsir']!.isRare, isTrue);
    expect(Data.species['bulbasaur']!.rarity, Rarity.rare);
    expect(Data.species['vaporeon']!.rarity, Rarity.rare);
    expect(Data.species['dragonite']!.rarity, Rarity.common);
    for (final legendary in [
      'articuno',
      'zapdos',
      'moltres',
      'mewtwo',
      'mew'
    ]) {
      expect(Data.species[legendary]!.rarity, Rarity.legendary,
          reason: legendary);
    }
  });

  test('ONDE ENCONTRAR lista inicial, estático, evento, troca e evolução', () {
    expect(
      habitatLines(Data.rarityFor('bulbasaur')).join('\n'),
      contains('INICIAL'),
    );
    expect(
      habitatLines(Data.rarityFor('bulbasaur')).join('\n'),
      contains('Laboratório do Carvalho'),
    );
    final articuno = habitatLines(Data.rarityFor('articuno')).join('\n');
    expect(articuno, contains('ESTÁTICO'));
    expect(articuno, contains('Ilhas Seafoam B4F'));
    final snorlax = habitatLines(Data.rarityFor('snorlax'));
    expect(snorlax, hasLength(2));
    expect(snorlax.join('\n'), contains('Poké Flauta'));
    expect(snorlax.join('\n'), contains('Rota 12'));
    expect(snorlax.join('\n'), contains('Rota 16'));
    final mew = habitatLines(Data.rarityFor('mew')).join('\n');
    expect(mew, contains('EVENTO'));
    expect(mew, contains('pós-jogo'));
    final beedrill = habitatLines(Data.rarityFor('beedrill')).join('\n');
    expect(beedrill, contains('TROCA'));
    expect(beedrill, contains('BUTTERFREE'));
    expect(
      habitatLines(Data.rarityFor('vaporeon')).join('\n'),
      contains('EVOLUÇÃO'),
    );
    final scytherRed = habitatLines(Data.rarityFor('scyther'), version: 'red');
    expect(scytherRed.join('\n'), contains('Zona do Safari'));
    expect(scytherRed.join('\n'), contains('PRÊMIO'));
    final porygonRed =
        habitatLines(Data.rarityFor('porygon'), version: 'red').join('\n');
    final porygonBlue =
        habitatLines(Data.rarityFor('porygon'), version: 'blue').join('\n');
    expect(porygonRed, contains('Nv26'));
    expect(porygonBlue, contains('Nv18'));
  });
}
