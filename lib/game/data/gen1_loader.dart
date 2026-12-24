/// Carregador do runtime a partir dos JSON reais da Gen 1.
///
/// Lê `assets/data/gen1/*.json` (gerados do pret/pokered por
/// `tools/build_data_from_pokered.py`), aplica as traduções pt-BR
/// (`text_pt.json`, `items_pt.json`) e monta um [GameData] completo com
/// espécies, golpes, itens, máquinas, encontros, lojas e treinadores.
library;

import 'dart:convert';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import '../gym_rewards.dart';
import 'gen1_adapter.dart';
import 'models.dart';

// Monta GameData completo a partir dos JSON da Gen 1.
class Gen1DataLoader {
  final AssetBundle bundle;
  Gen1DataLoader({AssetBundle? bundle}) : bundle = bundle ?? rootBundle;

  static const _base = 'assets/data/gen1';
  static const _shared = 'assets/data';

  /// Item fictício do single-player para as evoluções por troca (D15).
  static const linkCable = Item(
    id: 'link_cable',
    name: 'Cabo Link',
    desc: 'Cabo especial que faz POKéMON de troca evoluírem.',
    category: 'evolution',
    pocket: 'key',
    effect: {'kind': 'linkTrade'},
  );

  Future<GameData> load() async {
    // Lê todos os arquivos JSON necessários de uma vez.
    final typesJson = await _readMap('$_base/types.json');
    final movesJson = await _readMap('$_base/moves.json');
    final itemsJson = await _readMap('$_base/items.json');
    final speciesJson = await _readMap('$_base/species.json');
    final wildJson = await _readMap('$_base/wild.json');
    final fishingJson = await _readMap('$_base/fishing.json');
    final martsJson = await _readMap('$_base/marts.json');
    final trainersJson = await _readMap('$_base/trainers.json');
    final dialogueJson = await _readMap('$_base/trainer_dialogue.json');
    final instancesJson = await _readMap('$_base/trainer_instances.json');
    final textPtJson = await _readMap('$_base/text_pt.json');
    final itemsPtJson = await _readMap('$_base/items_pt.json');
    final speciesColorsJson = await _readMap('$_base/species_colors.json');
    final trainerColorsJson = await _readMap('$_base/trainer_colors.json');
    final startersJson = await _readMap('$_base/starters.json');
    final tradesJson = await _readMap('$_base/trades.json');
    final prizesJson = await _readMap('$_base/prizes.json');
    final stringsJson = await _readMap('$_shared/strings_pt.json');
    final stringsEnJson = await _readMap('$_shared/strings_en.json');

    final gen1 = Gen1DataAdapter.build(
      types: typesJson,
      moves: movesJson,
      items: itemsJson,
      species: speciesJson,
      wild: wildJson,
      fishing: fishingJson,
      marts: martsJson,
      trainers: trainersJson,
      dialogue: dialogueJson,
      instances: instancesJson,
      textPt: textPtJson,
      itemsPt: itemsPtJson,
      speciesColors: speciesColorsJson,
      trainerColors: trainerColorsJson,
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
      trainers: _buildTrainers(gen1, starters),
      encounters: gen1.encounters,
      fishing: gen1.fishing,
      shops: gen1.shops,
      tms: gen1.tms,
      trades: _buildTrades(tradesJson, gen1.species),
      prizes: _buildPrizes(prizesJson, gen1.species, gen1.items),
      strings: _parseStrings(stringsJson['strings']),
      stringsEn: _parseStrings(stringsEnJson['strings']),
      starters: starters,
      struggle: struggle,
    );
  }

  /// Lê `trades.json` (tabela `data/events/trades.asm`) validando espécies,
  /// conjuntos de diálogo e unicidade dos `textId`.
  static Map<String, TradeDef> _buildTrades(
    Map<String, dynamic> doc,
    Map<String, Species> species,
  ) {
    final raw = doc['trades'];
    if (raw is! List) {
      throw DataException('trades.json: "trades" deve ser uma lista');
    }
    const dialogSets = {'casual', 'happy', 'evolution'};
    final out = <String, TradeDef>{};
    final textIds = <String>{};
    for (final entry in raw) {
      if (entry is! Map) {
        throw DataException('trades.json: troca deve ser um objeto');
      }
      final id = entry['id']?.toString() ?? '';
      final give = entry['giveSpecies']?.toString() ?? '';
      final receive = entry['receiveSpecies']?.toString() ?? '';
      final nickname = entry['nickname']?.toString() ?? '';
      final dialogSet = entry['dialogSet']?.toString() ?? '';
      final textIdRaw = entry['textId'];
      final textId =
          textIdRaw is String && textIdRaw.isNotEmpty ? textIdRaw : null;
      if (id.isEmpty) throw DataException('trades.json: troca sem id');
      if (out.containsKey(id)) {
        throw DataException('trades.json: troca duplicada "$id"');
      }
      if (!species.containsKey(give)) {
        throw DataException(
            'trades.json: "$id" dá espécie "$give" inexistente');
      }
      if (!species.containsKey(receive)) {
        throw DataException(
            'trades.json: "$id" recebe espécie "$receive" inexistente');
      }
      if (nickname.isEmpty) {
        throw DataException('trades.json: "$id" sem apelido');
      }
      if (!dialogSets.contains(dialogSet)) {
        throw DataException(
            'trades.json: "$id" tem dialogSet "$dialogSet" inválido');
      }
      if (textId != null && !textIds.add(textId)) {
        throw DataException('trades.json: textId duplicado "$textId"');
      }
      out[id] = TradeDef(
        id: id,
        giveSpecies: give,
        receiveSpecies: receive,
        nickname: nickname,
        dialogSet: dialogSet,
        textId: textId,
      );
    }
    return out;
  }

  /// Lê `prizes.json` (bancas de moedas do Cassino do Red).
  static Map<String, PrizeVendorDef> _buildPrizes(
    Map<String, dynamic> doc,
    Map<String, Species> species,
    Map<String, Item> items,
  ) {
    final raw = doc['vendors'];
    if (raw is! List) {
      throw DataException('prizes.json: "vendors" deve ser uma lista');
    }
    final out = <String, PrizeVendorDef>{};
    final textIds = <String>{};
    for (final entry in raw) {
      if (entry is! Map) {
        throw DataException('prizes.json: banca deve ser um objeto');
      }
      final id = entry['id']?.toString() ?? '';
      final kind = entry['kind']?.toString() ?? '';
      final textId = entry['textId']?.toString() ?? '';
      final prizesRaw = entry['prizes'];
      if (id.isEmpty) throw DataException('prizes.json: banca sem id');
      if (out.containsKey(id)) {
        throw DataException('prizes.json: banca duplicada "$id"');
      }
      if (kind != 'mon' && kind != 'tm') {
        throw DataException('prizes.json: "$id" tem kind "$kind" inválido');
      }
      if (textId.isEmpty || !textIds.add(textId)) {
        throw DataException('prizes.json: textId inválido/duplicado em "$id"');
      }
      if (prizesRaw is! List || prizesRaw.isEmpty) {
        throw DataException('prizes.json: "$id" sem prêmios');
      }
      final prizes = <PrizeDef>[];
      for (final rawPrize in prizesRaw) {
        if (rawPrize is! Map) {
          throw DataException('prizes.json: prêmio inválido em "$id"');
        }
        final prizeKind = rawPrize['kind']?.toString() ?? '';
        final price = (rawPrize['price'] as num?)?.toInt() ?? 0;
        if (prizeKind != 'mon' && prizeKind != 'tm') {
          throw DataException(
              'prizes.json: prêmio "$id" com kind "$prizeKind" inválido');
        }
        if (price <= 0) {
          throw DataException('prizes.json: prêmio "$id" com preço inválido');
        }
        if (prizeKind == 'mon') {
          final sp = rawPrize['species']?.toString() ?? '';
          final level = (rawPrize['level'] as num?)?.toInt() ?? 0;
          if (!species.containsKey(sp)) {
            throw DataException(
                'prizes.json: "$id" oferece espécie "$sp" inexistente');
          }
          if (level < 1 || level > 100) {
            throw DataException('prizes.json: "$id" com nível $level inválido');
          }
          prizes.add(
              PrizeDef(kind: 'mon', species: sp, level: level, price: price));
        } else {
          final item = rawPrize['item']?.toString() ?? '';
          if (!items.containsKey(item)) {
            throw DataException(
                'prizes.json: "$id" oferece item "$item" inexistente');
          }
          prizes.add(PrizeDef(kind: 'tm', item: item, price: price));
        }
      }
      out[id] = PrizeVendorDef(
        id: id,
        kind: kind,
        textId: textId,
        prizes: prizes,
      );
    }
    return out;
  }

  // Deslocamento da party rival conforme inicial escolhido.
  static const _rivalPartyOffset = {
    'squirtle': 0,
    'bulbasaur': 1,
    'charmander': 2,
  };

  // Escolhe inicial rival com vantagem contra o jogador.
  static String _rivalPickFor(
    Gen1Data gen1,
    List<String> starters,
    String starter,
  ) {
    final sp = gen1.species[starter];
    if (sp == null) {
      return starters.firstWhere((id) => id != starter,
          orElse: () => starters.isEmpty ? '' : starters.first);
    }
    for (final candidate in starters) {
      if (candidate == starter) continue;
      final c = gen1.species[candidate];
      if (c == null) continue;
      if (gen1.typeChart.multiplier(c.type, sp.type) > 1.0) return candidate;
    }
    return starters.firstWhere((id) => id != starter, orElse: () => starter);
  }

  /// Converte as instâncias de mapa em [TrainerDef] com a chave usada pelo
  /// runtime (`NpcDef.trainerId`).
  ///
  /// Treinadores regulares usam o evento em minúsculas
  /// (`EVENT_BEAT_ROUTE_3_TRAINER_0` → `event_beat_route_3_trainer_0`); os
  /// especiais sem `TrainerHeader` (líderes, rivais) usam o nome do objeto no
  /// mapa (`trainer_<mapa>_<x>_<y>`).
  static Map<String, TrainerDef> _buildTrainers(
    Gen1Data gen1,
    List<String> starters,
  ) {
    // Indexa eventos de treinador pelo identificador original.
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
      final id = instance.trainerId ??
          (event != null
              ? event.event.toLowerCase()
              : 'trainer_${instance.mapId}_${instance.x}_${instance.y}');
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
        mapId: instance.mapId,
        sprite: instance.sprite.toLowerCase(),
        portrait: trainerClass.portraitAsset,
        palette: trainerClass.palette,
        sight: event?.sight ?? instance.sight ?? 0,
        moneyBonus: trainerClass.baseMoney,
        lines: before,
        afterLines: after,
        badge: gymRewardFor(instance.mapId, trainerClass.id)?.badge,
        team: trainerClass.parties[instance.party - 1],
        rivalTeams: _rivalTeams(trainerClass, instance.party, gen1, starters),
        aiRoutine: trainerClass.aiRoutine,
        aiUses: trainerClass.aiUses,
        moveChoiceMods: trainerClass.moveChoiceMods,
      );
    }
    return out;
  }

  // Monta times rivais específicos para cada inicial.
  static Map<String, List<TrainerMon>> _rivalTeams(
    Gen1TrainerClass trainerClass,
    int party,
    Gen1Data gen1,
    List<String> starters,
  ) {
    if (!trainerClass.id.startsWith('rival')) return const {};
    final base = party - 1;
    if (base < 0 || base + 2 >= trainerClass.parties.length) return const {};
    return {
      for (final starter in starters)
        starter: trainerClass.parties[base +
            (_rivalPartyOffset[_rivalPickFor(gen1, starters, starter)] ?? 0)],
    };
  }

  // Lê um JSON do bundle e garante objeto raiz.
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

  // Converte apenas entradas textuais do mapa JSON.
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
