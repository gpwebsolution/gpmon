import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  const newSpecies = [
    'larvinha',
    'casulito',
    'besouroso',
    'mentinho',
    'vidente',
    'oraculo',
    'fumacinha',
    'assombro',
    'espectro',
    'brigolino',
    'lutador',
    'campeao',
    'toxinho',
    'peconhento',
    'venenarca',
    'brisinha',
    'vendaval',
    'seixinho',
    'granito',
    'areinha',
    'dunazor',
    'nevinha',
    'glacial',
    'chispa',
    'folhaco',
    'braseiro',
    'marulho',
    'pedregulho',
  ];

  const newMoves = [
    'ferroada',
    'teia',
    'zumbido',
    'casulo',
    'ferrao',
    'hipnose',
    'onda_mental',
    'telecinese',
    'premunicao',
    'barreira',
    'susto',
    'mortalha',
    'maldade',
    'possessao',
    'sombra_noturna',
    'golpe_baixo',
    'soco_duplo',
    'treino',
    'contragolpe',
    'golpe_marcial',
    'agulha_toxica',
    'nevoa_toxica',
    'acido',
    'toxina',
    'golpe_venenoso',
    'bico_afiado',
    'ciclone',
    'cabecada',
    'rocha_viva',
    'fissura',
    'lama',
    'granizo',
    'presa_gelada',
    'drenar',
    'fotossintese',
  ];

  test('novas espécies têm sprites e cries gerados', () {
    for (final id in newSpecies) {
      expect(Data.species.containsKey(id), isTrue, reason: id);
      expect(
          File('assets/images/creatures/${id}_front.png').existsSync(), isTrue,
          reason: '$id front');
      expect(
          File('assets/images/creatures/${id}_back.png').existsSync(), isTrue,
          reason: '$id back');
      expect(File('assets/audio/cry_$id.wav').existsSync(), isTrue,
          reason: '$id cry');
    }
  });

  test('novos golpes têm animação e efeitos válidos', () {
    const knownEffects = {
      'inflictStatus',
      'statStage',
      'multiHit',
      'highCrit',
      'recoil',
      'drain',
    };
    for (final id in newMoves) {
      expect(Data.moves.containsKey(id), isTrue, reason: id);
      final move = Data.moves[id]!;
      expect(move.pp, greaterThan(0), reason: id);
      for (final effect in move.effects) {
        expect(knownEffects, contains(effect.kind),
            reason: '$id: ${effect.kind}');
      }
    }
  });

  test('TMs novas ensinam os golpes e estão na loja', () {
    const expected = {
      'tm09': 'ferroada',
      'tm10': 'onda_mental',
      'tm11': 'golpe_marcial',
    };
    final shopIds = Data.shops['tm']!.entries.map((e) => e.item).toSet();
    for (final entry in expected.entries) {
      final tm = Data.tms[entry.key];
      expect(tm, isNotNull, reason: entry.key);
      expect(tm!.move, entry.value, reason: entry.key);
      final item = Data.items[tm.item];
      expect(item?.effect['kind'], 'teach', reason: entry.key);
      expect(item?.effect['tm'], entry.key, reason: entry.key);
      expect(shopIds, contains(tm.item), reason: entry.key);
    }
  });

  test('novas espécies aparecem em encontros ou evoluem a partir delas', () {
    final encountered = <String>{
      for (final table in Data.encounters.values)
        for (final slot in table.slots) slot.species,
    };
    final evolvedFrom = <String>{
      for (final sp in Data.species.values)
        for (final evo in sp.evolutions) evo.to,
    };
    for (final id in newSpecies) {
      expect(
        encountered.contains(id) || evolvedFrom.contains(id),
        isTrue,
        reason: id,
      );
    }
    for (final id in ['chispa', 'folhaco', 'braseiro', 'marulho']) {
      expect(encountered, contains(id), reason: id);
    }
  });
}
