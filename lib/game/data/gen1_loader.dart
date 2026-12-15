/// Carregador do runtime a partir dos JSON reais da Gen 1.
///
/// Lê `assets/data/gen1/*.json` (gerados do pret/pokered por
/// `tools/build_data_from_pokered.py`), aplica as traduções pt-BR
/// (`text_pt.json`, `items_pt.json`) e monta um [GameData] completo com
/// espécies, golpes, itens, máquinas, encontros, lojas e treinadores.
library;

import 'dart:convert';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'gen1_adapter.dart';
import 'models.dart';

class Gen1DataLoader {
  final AssetBundle bundle;
  Gen1DataLoader({AssetBundle? bundle}) : bundle = bundle ?? rootBundle;

  static const _base = 'assets/data/gen1';
  static const _shared = 'assets/data';

  /// Item fictício do single-player para as evoluções por troca (D15).
  static const linkCable = Item(
    id: 'link_cable',
    name: 'Cabo Link',
    desc: 'Cabo especial que faz criaturas de troca evoluírem.',
    category: 'evolution',
    pocket: 'key',
    effect: {'kind': 'linkTrade'},
  );

  Future<GameData> load() async {
    final typesJson = await _readMap('$_base/types.json');
    final movesJson = await _readMap('$_base/moves.json');
    final itemsJson = await _readMap('$_base/items.json');
    final speciesJson = await _readMap('$_base/species.json');
    final wildJson = await _readMap('$_base/wild.json');
    final martsJson = await _readMap('$_base/marts.json');
    final trainersJson = await _readMap('$_base/trainers.json');
    final dialogueJson = await _readMap('$_base/trainer_dialogue.json');
    final instancesJson = await _readMap('$_base/trainer_instances.json');
    final textPtJson = await _readMap('$_base/text_pt.json');
    final itemsPtJson = await _readMap('$_base/items_pt.json');
    final startersJson = await _readMap('$_base/starters.json');
    final stringsJson = await _readMap('$_shared/strings_pt.json');
    final stringsEnJson = await _readMap('$_shared/strings_en.json');

    final gen1 = Gen1DataAdapter.build(
      types: typesJson,
      moves: movesJson,
      items: itemsJson,
      species: speciesJson,
      wild: wildJson,
      marts: martsJson,
      trainers: trainersJson,
      dialogue: dialogueJson,
      instances: instancesJson,
      textPt: textPtJson,
      itemsPt: itemsPtJson,
    );

    final starters = _stringList(startersJson['starters'], 'starters.json');
    for (final id in starters) {
      if (!gen1.species.containsKey(id)) {
        throw DataException('Inicial "$id" não existe em species.json');
      }
    }

    final struggle = gen1.moves['struggle'];
    if (struggle == null) {
      throw DataException(
          'Golpe de esforço "struggle" não existe em moves.json');
    }

    return GameData(
      typeChart: gen1.typeChart,
      moves: gen1.moves,
      species: gen1.species,
      items: {...gen1.items, linkCable.id: linkCable},
      trainers: _buildTrainers(gen1),
      encounters: gen1.encounters,
      shops: gen1.shops,
      tms: gen1.tms,
      strings: _parseStrings(stringsJson['strings']),
      stringsEn: _parseStrings(stringsEnJson['strings']),
      starters: starters,
      struggle: struggle,
    );
  }

  /// Converte as instâncias de mapa em [TrainerDef] com a chave usada pelo
  /// runtime (`NpcDef.trainerId`).
  ///
  /// Treinadores regulares usam o evento em minúsculas
  /// (`EVENT_BEAT_ROUTE_3_TRAINER_0` → `event_beat_route_3_trainer_0`); os
  /// especiais sem `TrainerHeader` (líderes, rivais) usam o nome do objeto no
  /// mapa (`trainer_<mapa>_<x>_<y>`).
  static Map<String, TrainerDef> _buildTrainers(Gen1Data gen1) {
    final events = {
      for (final event in gen1.trainerEvents) event.event: event,
    };
    final out = <String, TrainerDef>{};
    for (final instance in gen1.trainerInstances) {
      final trainerClass = gen1.trainerClasses[instance.trainerClass];
      if (trainerClass == null) {
        throw DataException(
          'trainer_instances.json: classe "${instance.trainerClass}" ausente',
        );
      }
      if (instance.party < 1 || instance.party > trainerClass.parties.length) {
        throw DataException(
          'trainer_instances.json: party ${instance.party} fora da faixa '
          'para "${instance.trainerClass}"',
        );
      }
      final event = instance.event == null ? null : events[instance.event];
      final id = event != null
          ? event.event.toLowerCase()
          : 'trainer_${instance.mapId}_${instance.x}_${instance.y}';
      if (out.containsKey(id)) {
        throw DataException(
            'trainer_instances.json: treinador duplicado "$id"');
      }
      final before = event != null && event.before.isNotEmpty
          ? event.before
          : instance.before;
      final after = event != null && event.after.isNotEmpty
          ? event.after
          : instance.after;
      out[id] = TrainerDef(
        id: id,
        name: trainerClass.name,
        trainerClass: trainerClass.id,
        sprite: instance.sprite.toLowerCase(),
        sight: event?.sight ?? instance.sight ?? 0,
        moneyBonus: trainerClass.baseMoney,
        lines: before,
        afterLines: after,
        team: trainerClass.parties[instance.party - 1],
      );
    }
    return out;
  }

  Future<Map<String, dynamic>> _readMap(String path) async {
    try {
      final raw = await bundle.loadString(path);
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw DataException('$path não contém um objeto JSON');
      }
      return decoded;
    } on DataException {
      rethrow;
    } catch (e) {
      throw DataException('Falha ao ler $path: $e');
    }
  }

  List<String> _stringList(Object? raw, String where) {
    if (raw is! List) throw DataException('$where deve ser uma lista');
    return [for (final value in raw) value.toString()];
  }

  Map<String, String> _parseStrings(Object? raw) {
    final result = <String, String>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (value is String) result[key.toString()] = value;
      });
    }
    return result;
  }
}
