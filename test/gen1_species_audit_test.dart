import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final species = (_json('assets/data/gen1/species.json')['species'] as List)
      .cast<Map<String, dynamic>>();

  test('151 espécies correspondem aos sprites nativos do manifesto', () {
    final manifest = _json('assets/images/pokemon/manifest.json');
    final meta = manifest['meta'] as Map<String, dynamic>;
    expect(meta['count'], 151);
    expect(meta['frontSize'], 56);
    expect(meta['backSize'], 32);
    expect(meta['iconSize'], 16);
    expect(meta['source'], 'pret/pokered');
    expect((meta['pokeredCommit'] as String), hasLength(40));

    final entries = (manifest['pokemon'] as List).cast<Map<String, dynamic>>();
    expect(entries, hasLength(151));
    final byDex = {for (final e in entries) e['dex'] as int: e};
    expect(byDex, hasLength(151));

    for (final sp in species) {
      final dex = sp['dexNumber'] as int;
      final entry = byDex[dex];
      expect(entry, isNotNull, reason: 'dex $dex');
      expect(entry!['key'], sp['key'], reason: 'dex $dex');
      final name = dex.toString().padLeft(3, '0');
      expect(entry['front'], 'assets/images/pokemon/front/$name.png');
      expect(entry['back'], 'assets/images/pokemon/back/$name.png');
      expect(entry['icon'], 'assets/images/pokemon/icons/$name.png');
      expect(entry['frontPlaceholder'], isFalse, reason: 'dex $dex');
      expect(entry['backPlaceholder'], isFalse, reason: 'dex $dex');
      expect(entry['source'] as String, startsWith('pret/pokered@'));
      expect(entry['iconSource'] as String, startsWith('pret/pokered@'));
      for (final key in ['front', 'back', 'icon']) {
        expect(File(entry[key] as String).existsSync(), isTrue,
            reason: '${sp['key']} sem $key');
      }
    }
  });

  test('stats, tipos, EXP, evoluções, learnsets e Pokédex batem com o Red', () {
    expect(species.map((s) => s['dexNumber']).toList(),
        List<int>.generate(151, (i) => i + 1));
    expect(species.map((s) => s['internalIndex']).toSet(), hasLength(151));
    expect(species.map((s) => s['key']).toSet(), hasLength(151));
    expect(species.map((s) => s['slug']).toSet(), hasLength(151));

    final typeKeys = {
      for (final t in (_json('assets/data/gen1/types.json')['types'] as List))
        (t as Map)['key'] as String,
    };
    final moveKeys = {
      for (final m in (_json('assets/data/gen1/moves.json')['moves'] as List))
        (m as Map)['key'] as String,
    };
    final itemKeys = {
      for (final i in (_json('assets/data/gen1/items.json')['items'] as List))
        (i as Map)['key'] as String,
      for (final m
          in (_json('assets/data/gen1/items.json')['machines'] as List))
        (m as Map)['key'] as String,
    };
    final speciesKeys = species.map((s) => s['key'] as String).toSet();

    const growthCounts = {
      'MEDIUM_FAST': 80,
      'MEDIUM_SLOW': 40,
      'SLOW': 26,
      'FAST': 5,
    };
    const statBounds = {
      'hp': (10, 250),
      'attack': (5, 134),
      'defense': (5, 180),
      'speed': (15, 140),
      'special': (20, 154),
    };
    const methodCounts = {'LEVEL': 52, 'ITEM': 16, 'TRADE': 4};
    const stoneItems = {
      'MOON_STONE': 4,
      'WATER_STONE': 4,
      'FIRE_STONE': 3,
      'LEAF_STONE': 3,
      'THUNDER_STONE': 2,
    };

    final growth = <String, int>{};
    final methods = <String, int>{};
    final stones = <String, int>{};

    for (final sp in species) {
      final key = sp['key'] as String;
      final spTypes = (sp['types'] as List).cast<String>();
      expect(spTypes, isNotEmpty, reason: key);
      expect(spTypes.toSet(), hasLength(spTypes.length), reason: key);
      expect(spTypes.length, lessThanOrEqualTo(2), reason: key);
      for (final t in spTypes) {
        expect(typeKeys, contains(t), reason: '$key tipo $t');
      }

      final stats = (sp['baseStats'] as Map).cast<String, int>();
      expect(stats.keys.toSet(), statBounds.keys.toSet(), reason: key);
      for (final entry in statBounds.entries) {
        expect(stats[entry.key] as int,
            inInclusiveRange(entry.value.$1, entry.value.$2),
            reason: '$key ${entry.key}');
      }
      expect(sp['catchRate'] as int, inInclusiveRange(3, 255), reason: key);
      expect(sp['baseExp'] as int, inInclusiveRange(20, 255), reason: key);
      final rate = sp['growthRate'] as String;
      expect(growthCounts.keys, contains(rate), reason: '$key growth');
      growth[rate] = (growth[rate] ?? 0) + 1;

      final level1 = (sp['level1Moves'] as List).cast<String>();
      expect(level1, isNotEmpty, reason: key);
      expect(level1.length, lessThanOrEqualTo(4), reason: key);
      expect(level1.toSet(), hasLength(level1.length), reason: key);
      for (final mv in level1) {
        expect(moveKeys, contains(mv), reason: '$key level1 $mv');
      }

      var lastLevel = 0;
      final learnset = (sp['learnset'] as List).cast<Map<String, dynamic>>();
      expect(learnset.length, lessThanOrEqualTo(8), reason: key);
      for (final learn in learnset) {
        final level = learn['level'] as int;
        expect(level, inInclusiveRange(1, 100), reason: key);
        expect(level, greaterThan(lastLevel), reason: '$key learnset ordem');
        lastLevel = level;
        expect(moveKeys, contains(learn['move']),
            reason: '$key ${learn['move']}');
      }
      for (final mv in (sp['tmhm'] as List).cast<String>()) {
        expect(moveKeys, contains(mv), reason: '$key tmhm $mv');
      }

      final evolutions =
          (sp['evolutions'] as List).cast<Map<String, dynamic>>();
      for (final evo in evolutions) {
        final method = evo['method'] as String;
        expect(methodCounts.keys, contains(method), reason: key);
        methods[method] = (methods[method] ?? 0) + 1;
        expect(speciesKeys, contains(evo['species']), reason: '$key evo');
        if (method == 'ITEM') {
          expect(evo['level'], 1, reason: '$key item evo level');
          final item = evo['item'] as String;
          expect(stoneItems.keys, contains(item), reason: '$key item $item');
          expect(itemKeys, contains(item), reason: '$key item $item');
          stones[item] = (stones[item] ?? 0) + 1;
        } else {
          expect(evo['item'], isNull, reason: '$key evo item');
          expect(evo['level'] as int, inInclusiveRange(1, 100),
              reason: '$key evo level');
        }
      }

      final dex = (sp['dex'] as Map).cast<String, dynamic>();
      expect(dex['category'] as String, isNotEmpty, reason: key);
      expect(dex['heightFeet'] as int, inInclusiveRange(0, 28), reason: key);
      expect(dex['heightInches'] as int, inInclusiveRange(0, 11), reason: key);
      expect(dex['weightTenthsLb'] as int, inInclusiveRange(1, 10140),
          reason: key);
      final pages = (dex['textPages'] as List).cast<List>();
      expect(pages, isNotEmpty, reason: key);
      for (final page in pages) {
        expect(page, isNotEmpty, reason: key);
        for (final line in page) {
          expect(line, isA<String>(), reason: key);
          expect((line as String).trim(), isNotEmpty, reason: key);
        }
      }
    }

    expect(growth, growthCounts);
    expect(methods, methodCounts);
    expect(stones, stoneItems);

    for (final entry in statBounds.entries) {
      final values =
          species.map((s) => (s['baseStats'] as Map)[entry.key] as int);
      expect(values.reduce(min), entry.value.$1, reason: 'mínimo ${entry.key}');
      expect(values.reduce(max), entry.value.$2, reason: 'máximo ${entry.key}');
    }
    final catchRates = species.map((s) => s['catchRate'] as int).toList()
      ..sort();
    expect(catchRates.first, 3);
    expect(catchRates.last, 255);
    final baseExps = species.map((s) => s['baseExp'] as int).toList()..sort();
    expect(baseExps.first, 20);
    expect(baseExps.last, 255);

    Map<String, dynamic> byKey(String key) =>
        species.firstWhere((s) => s['key'] == key);
    final mewtwo = byKey('MEWTWO');
    expect(mewtwo['baseStats'], {
      'hp': 106,
      'attack': 110,
      'defense': 90,
      'speed': 130,
      'special': 154,
    });
    expect(mewtwo['catchRate'], 3);
    expect(mewtwo['baseExp'], 220);
    expect(mewtwo['growthRate'], 'SLOW');
    expect(mewtwo['types'], ['PSYCHIC']);
    expect((mewtwo['dex'] as Map)['category'], 'GENETIC');

    final snorlax = byKey('SNORLAX');
    expect((snorlax['baseStats'] as Map)['hp'], 160);
    expect((snorlax['dex'] as Map)['weightTenthsLb'], 10140);

    final magikarp = byKey('MAGIKARP');
    expect(magikarp['catchRate'], 255);
    expect(magikarp['baseExp'], 20);
    expect(magikarp['level1Moves'], ['SPLASH']);

    final eevee = byKey('EEVEE');
    expect(eevee['evolutions'], hasLength(3));
    expect(
      (eevee['evolutions'] as List)
          .map((e) => '${(e as Map)['item']}:${e['species']}'),
      ['FIRE_STONE:FLAREON', 'THUNDER_STONE:JOLTEON', 'WATER_STONE:VAPOREON'],
    );

    final tradeEvolutions = {
      for (final sp in species)
        if ((sp['evolutions'] as List)
            .any((e) => (e as Map)['method'] == 'TRADE'))
          sp['key'] as String,
    };
    expect(tradeEvolutions, {'KADABRA', 'MACHOKE', 'GRAVELER', 'HAUNTER'});
  });
}
