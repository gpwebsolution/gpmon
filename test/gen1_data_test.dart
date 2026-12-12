import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/core/exp_gen1.dart';
import 'package:gpmon/core/type_chart.dart';

Map<String, dynamic> _load(String name) {
  final file = File('assets/data/gen1/$name');
  if (!file.existsSync()) {
    throw StateError('faltando ${file.path}');
  }
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

List<Map<String, dynamic>> _list(Map<String, dynamic> doc, String key) =>
    (doc[key] as List).cast<Map<String, dynamic>>();

String _camel(String snake) {
  final parts = snake.toLowerCase().split('_');
  return parts.first +
      parts.skip(1).map((p) => p[0].toUpperCase() + p.substring(1)).join();
}

String _snake(String camel) {
  final buffer = StringBuffer();
  for (var i = 0; i < camel.length; i++) {
    final char = camel[i];
    if (char == char.toUpperCase() && char != char.toLowerCase() && i > 0) {
      buffer.write('_');
    }
    buffer.write(char.toUpperCase());
  }
  return buffer.toString();
}

const _expAt100 = <String, int>{
  'MEDIUM_FAST': 1000000,
  'SLIGHTLY_FAST': 849970,
  'SLIGHTLY_SLOW': 949930,
  'MEDIUM_SLOW': 1059860,
  'FAST': 800000,
  'SLOW': 1250000,
};

void main() {
  final speciesDoc = _load('species.json');
  final movesDoc = _load('moves.json');
  final typesDoc = _load('types.json');
  final itemsDoc = _load('items.json');
  final trainersDoc = _load('trainers.json');
  final wildDoc = _load('wild.json');

  final species = _list(speciesDoc, 'species');
  final moves = _list(movesDoc, 'moves');
  final types = _list(typesDoc, 'types');
  final matchups = _list(typesDoc, 'matchups');
  final items = _list(itemsDoc, 'items');
  final machines = _list(itemsDoc, 'machines');
  final trainers = _list(trainersDoc, 'classes');
  final wild = _list(wildDoc, 'maps');

  group('dados Gen 1', () {
    test('arquivos gerados existem', () {
      for (final name in [
        'species.json',
        'moves.json',
        'types.json',
        'items.json',
        'trainers.json',
        'wild.json',
      ]) {
        expect(File('assets/data/gen1/$name').existsSync(), isTrue,
            reason: name);
      }
    });

    test('151 espécies com Pokédex e índice interno únicos', () {
      expect(species, hasLength(151));
      expect(
        species.map((s) => s['dexNumber'] as int).toList(),
        List<int>.generate(151, (i) => i + 1),
      );
      expect(species.map((s) => s['internalIndex']).toSet(), hasLength(151));
      for (final s in species) {
        expect(s['name'], isA<String>(), reason: '${s['key']}');
        expect((s['types'] as List), isNotEmpty, reason: '${s['key']}');
        expect(s['dex'], isNotNull, reason: '${s['key']}');
      }
    });

    test('tabela de tipos bate com lib/core/type_chart.dart', () {
      expect(types, hasLength(15));
      expect(matchups, hasLength(typeEffects.length));

      final json = <String, int>{
        for (final m in matchups)
          '${m['attacker']}:${m['defender']}': m['factor'] as int,
      };
      for (final e in typeEffects) {
        final key =
            '${e.attacker.name.toUpperCase()}:${e.defender.name.toUpperCase()}';
        expect(json[key], e.factor, reason: key);
      }
      for (final entry in json.entries) {
        final parts = entry.key.split(':');
        final attacker = PokemonType.values.byName(parts[0].toLowerCase());
        final defender = PokemonType.values.byName(parts[1].toLowerCase());
        expect(TypeChart.factorOf(attacker, defender), entry.value,
            reason: entry.key);
      }
    });

    test('categoria físico/especial segue o tipo', () {
      for (final t in types) {
        final type =
            PokemonType.values.byName((t['key'] as String).toLowerCase());
        final physical = t['category'] == 'physical';
        expect(TypeChart.isPhysical(type), physical,
            reason: t['key'] as String);
      }
    });

    test('curvas de crescimento batem com ExpGen1', () {
      expect(_expAt100.keys.toSet(),
          GrowthRate.values.map((g) => _snake(g.name)).toSet());
      for (final s in species) {
        final key = s['growthRate'] as String;
        final growth = GrowthRate.values.byName(_camel(key));
        expect(
          ExpGen1.expForLevel(growth, 100),
          _expAt100[key],
          reason: '${s['key']} ($key)',
        );
      }
    });

    test('stats base conferem com o pokered (Bulbasaur e Mew)', () {
      Map<String, dynamic> byKey(String key) =>
          species.firstWhere((s) => s['key'] == key);
      final bulba = byKey('BULBASAUR');
      expect(bulba['baseStats'], {
        'hp': 45,
        'attack': 49,
        'defense': 49,
        'speed': 45,
        'special': 65,
      });
      expect(bulba['types'], ['GRASS', 'POISON']);
      expect(bulba['catchRate'], 45);
      expect(bulba['baseExp'], 64);
      final mew = byKey('MEW');
      expect(mew['baseStats'], {
        'hp': 100,
        'attack': 100,
        'defense': 100,
        'speed': 100,
        'special': 100,
      });
      expect(mew['types'], ['PSYCHIC', 'PSYCHIC']);
    });

    test('165 golpes com ids contíguos e Tackle correto', () {
      expect(moves, hasLength(165));
      expect(moves.map((m) => m['id'] as int).toList(),
          List<int>.generate(165, (i) => i + 1));
      final tackle = moves.firstWhere((m) => m['key'] == 'TACKLE');
      expect(tackle['effect'], 'NO_ADDITIONAL_EFFECT');
      expect(tackle['power'], 35);
      expect(tackle['type'], 'NORMAL');
      expect(tackle['accuracy'], 95);
      expect(tackle['pp'], 35);
      for (final m in moves) {
        expect(m['power'] as int, inInclusiveRange(0, 255),
            reason: m['key'] as String);
        expect(m['accuracy'] as int, inInclusiveRange(0, 100),
            reason: m['key'] as String);
        expect(m['pp'] as int, inInclusiveRange(1, 40),
            reason: m['key'] as String);
      }
    });

    test('referências cruzadas de espécies, golpes e itens existem', () {
      final speciesKeys = species.map((s) => s['key']).toSet();
      final moveKeys = moves.map((m) => m['key']).toSet();
      final typeKeys = types.map((t) => t['key']).toSet();
      final itemKeys = <Object?>{
        ...items.map((i) => i['key']),
        ...machines.map((m) => m['key']),
      };
      for (final s in species) {
        for (final t in s['types'] as List) {
          expect(typeKeys, contains(t), reason: '${s['key']} tipo $t');
        }
        final learnMoves = <Object?>[
          ...(s['level1Moves'] as List),
          ...(s['tmhm'] as List),
          for (final l in s['learnset'] as List) (l as Map)['move'],
        ];
        for (final mv in learnMoves) {
          expect(moveKeys, contains(mv), reason: '${s['key']} golpe $mv');
        }
        for (final e in s['evolutions'] as List) {
          final evo = e as Map;
          expect(speciesKeys, contains(evo['species']),
              reason: '${s['key']} evo');
          if (evo['method'] == 'ITEM') {
            expect(itemKeys, contains(evo['item']), reason: '${s['key']} item');
          }
        }
      }
      for (final m in moves) {
        expect(typeKeys, contains(m['type']), reason: m['key'] as String);
      }
      for (final machine in machines) {
        expect(moveKeys, contains(machine['move']),
            reason: machine['key'] as String);
      }
    });

    test('itens e máquinas com ids do pokered', () {
      expect(items, hasLength(83));
      expect(items.map((i) => i['id'] as int).toList(),
          List<int>.generate(83, (i) => i + 1));
      expect(machines, hasLength(55));
      expect(machines.map((m) => m['id'] as int).toList(),
          List<int>.generate(55, (i) => 196 + i));
      expect(machines.first['key'], 'HM01');
      expect(machines.last['key'], 'TM50');
      expect(items.first['key'], 'MASTER_BALL');
    });

    test('47 treinadores com parties válidas', () {
      expect(trainers, hasLength(47));
      expect(trainers.map((t) => t['id'] as int).toList(),
          List<int>.generate(47, (i) => i + 1));
      final dexNumbers = species.map((s) => s['dexNumber'] as int).toSet();
      const unused = {'UNUSED_JUGGLER', 'CHIEF'};
      for (final c in trainers) {
        final parties = c['parties'] as List;
        if (!unused.contains(c['key'])) {
          expect(parties, isNotEmpty, reason: c['key'] as String);
        }
        for (final rawParty in parties) {
          final party = (rawParty as List).cast<Map<String, dynamic>>();
          expect(party, isNotEmpty, reason: c['key'] as String);
          for (final mon in party) {
            expect(dexNumbers, contains(mon['species']),
                reason: c['key'] as String);
            expect(mon['level'] as int, inInclusiveRange(1, 100));
          }
        }
      }
    });

    test('58 áreas selvagens com 10 slots quando há encontro', () {
      expect(wild, hasLength(58));
      expect(wild.map((w) => w['key']).toSet(), hasLength(58));
      final dexNumbers = species.map((s) => s['dexNumber'] as int).toSet();
      for (final area in wild) {
        for (final kind in ['grass', 'water']) {
          final data = area[kind] as Map<String, dynamic>?;
          if (data == null) continue;
          final rate = data['rate'] as int;
          final slots = (data['slots'] as List).cast<Map<String, dynamic>>();
          if (rate > 0) {
            expect(slots, hasLength(10), reason: '${area['key']}/$kind');
          }
          for (final slot in slots) {
            expect(dexNumbers, contains(slot['species']),
                reason: area['key'] as String);
            expect(slot['level'] as int, inInclusiveRange(1, 100));
          }
        }
      }
    });
  });
}
