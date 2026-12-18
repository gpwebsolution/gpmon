import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/core/trainer_ai_gen1.dart';

Map<String, dynamic> _load(String name) =>
    jsonDecode(File('assets/data/gen1/$name').readAsStringSync())
        as Map<String, dynamic>;

List<Map<String, dynamic>> _list(Map<String, dynamic> doc, String key) =>
    (doc[key] as List).cast<Map<String, dynamic>>();

String? _findPokered() {
  final candidates = <String>[
    if (Platform.environment['POKERED'] != null)
      Platform.environment['POKERED']!,
    '/tmp/pokered',
    'assets_src/pokered',
  ];
  for (final path in candidates) {
    if (File('$path/engine/battle/trainer_ai.asm').existsSync()) {
      return path;
    }
  }
  return null;
}

bool _hasPython() {
  try {
    return Process.runSync('python3', ['--version']).exitCode == 0;
  } on ProcessException {
    return false;
  }
}

void main() {
  final species = _list(_load('species.json'), 'species');
  final moves = _list(_load('moves.json'), 'moves');
  final typesDoc = _load('types.json');
  final matchups = _list(typesDoc, 'matchups');
  final trainers = _list(_load('trainers.json'), 'classes');
  final marts = _list(_load('marts.json'), 'marts');
  final dialogue = _list(_load('trainer_dialogue.json'), 'trainers');
  final instances = _list(_load('trainer_instances.json'), 'trainers');
  final scriptBindings = _load('script_bindings.json');

  group('âncoras do pokered (sempre rodam)', () {
    test('meta identifica pret/pokered, formato 1 e contagens', () {
      const counts = {
        'species.json': 151,
        'moves.json': 165,
        'types.json': 15,
        'items.json': 83,
        'marts.json': 16,
        'trainer_dialogue.json': 322,
        'trainer_instances.json': 334,
        'trainers.json': 47,
        'wild.json': 58,
        'wild_red.json': 58,
        'wild_blue.json': 58,
        'fishing.json': 3,
        'trades.json': 10,
        'prizes.json': 3,
        'prizes_red.json': 3,
        'prizes_blue.json': 3,
      };
      for (final entry in counts.entries) {
        final doc = _load(entry.key);
        final meta = doc['meta'] as Map<String, dynamic>;
        expect(meta['source'], 'pret/pokered', reason: entry.key);
        expect(meta['formatVersion'], 1, reason: entry.key);
        expect(meta['count'], entry.value, reason: entry.key);
      }
    });

    test('matchups conhecidos de type_matchups.asm', () {
      final factors = <String, int>{
        for (final m in matchups)
          '${m['attacker']}:${m['defender']}': m['factor'] as int,
      };
      expect(factors['WATER:FIRE'], 20);
      expect(factors['FIRE:GRASS'], 20);
      expect(factors['NORMAL:ROCK'], 5);
      expect(factors['ELECTRIC:GROUND'], 0);
      expect(factors['GHOST:PSYCHIC'], 0);
      expect(factors['ICE:WATER'], 5);
      expect(matchups, hasLength(82));
    });

    test('effectIds de move_effect_constants.asm', () {
      int effect(String key) =>
          moves.firstWhere((m) => m['key'] == key)['effectId'] as int;
      expect(effect('POUND'), 0x00);
      expect(effect('THUNDERBOLT'), 0x06);
      expect(effect('GROWL'), 0x12);
      expect(effect('SLEEP_POWDER'), 0x20);
      expect(effect('SUPER_FANG'), 0x28);
      expect(effect('SWORDS_DANCE'), 0x32);
      expect(effect('TRANSFORM'), 0x39);
      expect(effect('TOXIC'), 0x42);
      for (final m in moves) {
        expect(m['effectId'] as int, inInclusiveRange(0x00, 0x56),
            reason: m['key'] as String);
      }
    });

    test('IA por classe de ai_pointers.asm', () {
      Map<String, dynamic> byClass(String key) =>
          trainers.firstWhere((c) => c['key'] == key);
      void expectAi(String key, List<int> mods, String routine, int uses) {
        final c = byClass(key);
        expect(c['moveChoiceMods'], mods, reason: key);
        final ai = c['ai'] as Map<String, dynamic>;
        expect(ai['routine'], routine, reason: key);
        expect(ai['uses'], uses, reason: key);
        expect(AiRoutine.fromAsm(routine), isNotNull, reason: key);
      }

      expectAi('YOUNGSTER', const [], 'GenericAI', 3);
      expectAi('SUPER_NERD', const [1, 2], 'GenericAI', 3);
      expectAi('BROCK', const [1], 'BrockAI', 5);
      expectAi('MISTY', const [1, 3], 'MistyAI', 1);
      expectAi('LT_SURGE', const [1, 3], 'LtSurgeAI', 1);
      expectAi('ERIKA', const [1, 3], 'ErikaAI', 1);
      expectAi('KOGA', const [1, 3], 'KogaAI', 2);
      expectAi('SABRINA', const [1, 3], 'SabrinaAI', 1);
      expectAi('BLAINE', const [1, 3], 'BlaineAI', 2);
      expectAi('LORELEI', const [1, 2, 3], 'LoreleiAI', 2);
      expectAi('BRUNO', const [1], 'BrunoAI', 2);
      expectAi('AGATHA', const [1], 'AgathaAI', 2);
      expectAi('LANCE', const [1, 3], 'LanceAI', 1);
    });

    test('lojas de marts.asm resolvem itens e máquinas', () {
      final itemsDoc = _load('items.json');
      final itemIds = {
        for (final i in _list(itemsDoc, 'items')) i['id'] as int,
        for (final m in _list(itemsDoc, 'machines')) m['id'] as int,
      };
      final byKey = {for (final m in marts) m['key'] as String: m};
      expect(byKey.keys.toSet(), hasLength(16));
      expect(byKey['VIRIDIAN_MART_CLERK']!['items'], hasLength(4));
      final celadon = byKey['CELADON_MART2_F_CLERK2']!['items'] as List;
      expect(celadon.first['key'], 'TM_DOUBLE_TEAM');
      expect(celadon.first['id'] as int, inInclusiveRange(196, 250));
      expect(
        marts.where((m) => m['unreferenced'] == true).length,
        2,
      );
      for (final mart in marts) {
        final stock = mart['items'] as List;
        expect(stock, isNotEmpty, reason: mart['key'] as String);
        for (final item in stock) {
          expect(itemIds, contains((item as Map)['id']),
              reason: '${mart['key']}/${item['key']}');
        }
      }
    });

    test('falas de treinador e texto de Pokédex vêm do pokered', () {
      expect(dialogue, hasLength(322));
      expect(dialogue.map((d) => d['event']).toSet(), hasLength(322));
      final agatha = dialogue.firstWhere(
        (d) => d['event'] == 'EVENT_BEAT_AGATHAS_ROOM_TRAINER_0',
      );
      expect(agatha['map'], 'AgathasRoom');
      expect(agatha['sight'], 0);
      final before = agatha['before'] as List;
      expect(before.first, ['I am AGATHA of', 'the ELITE FOUR!']);
      for (final row in dialogue) {
        for (final key in ['before', 'end', 'after']) {
          expect(row[key], isNotEmpty, reason: '${row['event']}/$key');
        }
      }

      final bulbasaur = species.firstWhere((s) => s['key'] == 'BULBASAUR');
      final dex = bulbasaur['dex'] as Map<String, dynamic>;
      final pages = dex['textPages'] as List;
      expect(pages, hasLength(2));
      expect(pages.first,
          ['A strange seed was', 'planted on its', 'back at birth.']);
      for (final sp in species) {
        final entry = sp['dex'] as Map<String, dynamic>;
        expect(entry['textPages'], isNotEmpty, reason: sp['key'] as String);
      }
    });

    test('treinadores de mapa ligam objeto, classe/party e evento', () {
      expect(instances, hasLength(334));
      final withEvent = instances.where((i) => i['event'] != null).toList();
      expect(withEvent, hasLength(310));
      expect(instances.where((i) => i['event'] == null), hasLength(24));
      expect(withEvent.map((i) => i['event']).toSet(), hasLength(310));
      final celadon = instances.firstWhere(
        (i) => i['text'] == 'TEXT_CELADONGYM_COOLTRAINER_F1',
      );
      expect(celadon['class'], 'LASS');
      expect(celadon['party'], 17);
      expect(celadon['event'], 'EVENT_BEAT_CELADON_GYM_TRAINER_0');
      expect(celadon['sight'], 2);
      final erika = instances.firstWhere(
        (i) => i['text'] == 'TEXT_CELADONGYM_ERIKA',
      );
      expect(erika['class'], 'ERIKA');
      expect(erika['event'], isNull);
      final dialogueEvents = dialogue.map((d) => d['event']).toSet();
      for (final instance in withEvent) {
        expect(dialogueEvents, contains(instance['event']));
      }
    });

    test('scripts Gen 1 têm vínculos textId → script válidos', () {
      final meta = scriptBindings['meta'] as Map<String, dynamic>;
      expect(meta['source'], 'pret/pokered');
      expect(meta['formatVersion'], 1);
      final bindings =
          (scriptBindings['bindings'] as Map).cast<String, dynamic>();
      expect(meta['count'], bindings.length);
      expect(bindings.length, greaterThanOrEqualTo(20));
      final index = (jsonDecode(
        File('assets/scripts/gen1/index.json').readAsStringSync(),
      ) as List)
          .cast<String>()
          .toSet();
      expect(index, contains(bindings['TEXT_ROUTE1_YOUNGSTER1']));
      for (final scriptId in bindings.values) {
        expect(index, contains(scriptId));
        final script = jsonDecode(
          File('assets/scripts/gen1/$scriptId.json').readAsStringSync(),
        ) as Map<String, dynamic>;
        expect(script['id'], scriptId);
      }
    });

    test('151 espécies e 165 golpes têm chaves únicas', () {
      expect(species.map((s) => s['key']).toSet(), hasLength(151));
      expect(moves.map((m) => m['key']).toSet(), hasLength(165));
      expect((typesDoc['meta'] as Map<String, dynamic>)['matchupCount'], 82);
    });
  });

  final pokered = _findPokered();
  final skip = pokered == null
      ? 'checkout do pokered ausente (defina POKERED ou use /tmp/pokered)'
      : (!_hasPython() ? 'python3 indisponível' : null);

  test(
    'verify_parity.py regenera e confere byte a byte com o pokered',
    () {
      final result = Process.runSync(
        'python3',
        ['tools/verify_parity.py', '--pokered', pokered!],
      );
      expect(
        result.exitCode,
        0,
        reason: '${result.stdout}\n${result.stderr}',
      );
      expect(result.stdout, contains('Paridade: OK'));
    },
    skip: skip ?? false,
  );
}
