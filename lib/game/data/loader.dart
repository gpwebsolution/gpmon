/// Carregadores tipados e validadores dos JSON em assets/data.
///
/// Falham alto: qualquer referência quebrada (golpe, espécie, item, treinador)
/// gera [DataException] com o caminho do arquivo e o id problemático.
library;

import 'dart:convert';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'models.dart';

class GameDataLoader {
  final AssetBundle bundle;
  GameDataLoader({AssetBundle? bundle}) : bundle = bundle ?? rootBundle;

  static const _base = 'assets/data';

  Future<GameData> load() async {
    final typesJson = await _readMap('$_base/types.json');
    final movesJson = await _readMap('$_base/moves.json');
    final abilitiesJson = await _readMap('$_base/abilities.json');
    final speciesJson = await _readMap('$_base/species.json');
    final itemsJson = await _readMap('$_base/items.json');
    final trainersJson = await _readMap('$_base/trainers.json');
    final encountersJson = await _readMap('$_base/encounters.json');
    final shopsJson = await _readMap('$_base/shops.json');
    final tmsJson = await _readMap('$_base/tms.json');
    final stringsJson = await _readMap('$_base/strings_pt.json');
    final stringsEnJson = await _readMap('$_base/strings_en.json');

    final typeChart = _parseTypes(typesJson);
    final moves = _parseMoves(movesJson);
    final abilities = _parseAbilities(abilitiesJson);
    final items = _parseItems(itemsJson);
    final species = _parseSpecies(speciesJson, moves, abilities);
    final trainers = _parseTrainers(trainersJson, species);
    final encounters = _parseEncounters(encountersJson, species);
    final shops = _parseShops(shopsJson, items);
    final tms = _parseTms(tmsJson, moves, items);

    final starters =
        _stringList(stringsJson['starters'], 'strings_pt.starters');
    for (final id in starters) {
      if (!species.containsKey(id)) {
        throw DataException('Inicial "$id" não existe em species.json');
      }
    }

    final struggleId = stringsJson['struggle'] as String? ?? 'struggle';
    final struggle = moves[struggleId];
    if (struggle == null) {
      throw DataException(
          'Golpe de esforço "$struggleId" não existe em moves.json');
    }

    final strings = _parseStrings(stringsJson['strings']);
    final stringsEn = _parseStrings(stringsEnJson['strings']);

    return GameData(
      typeChart: typeChart,
      moves: moves,
      species: species,
      abilities: abilities,
      items: items,
      trainers: trainers,
      encounters: encounters,
      shops: shops,
      tms: tms,
      strings: strings,
      stringsEn: stringsEn,
      starters: starters,
      struggle: struggle,
    );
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

  List<Map<String, dynamic>> _mapList(Object? raw, String where) {
    if (raw is! List) throw DataException('$where deve ser uma lista');
    final out = <Map<String, dynamic>>[];
    for (var i = 0; i < raw.length; i++) {
      final value = raw[i];
      if (value is! Map) throw DataException('$where[$i] deve ser um objeto');
      out.add(Map<String, dynamic>.from(value));
    }
    return out;
  }

  List<String> _stringList(Object? raw, String where) {
    if (raw is! List) throw DataException('$where deve ser uma lista');
    return [for (final v in raw) v.toString()];
  }

  ElementType _type(Object? id, String where) {
    final name = id?.toString();
    for (final t in ElementType.values) {
      if (t.name == name) return t;
    }
    throw DataException('$where: tipo desconhecido "$id"');
  }

  TypeChart _parseTypes(Map<String, dynamic> json) {
    final chart = <ElementType, Map<ElementType, double>>{
      for (final t in ElementType.values)
        t: {for (final d in ElementType.values) d: 1.0},
    };
    final raw = json['chart'];
    if (raw is! Map) throw DataException('types.json: campo chart ausente');
    raw.forEach((atkId, value) {
      final atk = _type(atkId, 'types.chart');
      if (value is! Map) {
        throw DataException('types.chart.$atkId deve ser um objeto');
      }
      value.forEach((defId, mult) {
        final def = _type(defId, 'types.chart.$atkId');
        if (mult is! num) {
          throw DataException('types.chart.$atkId.$defId deve ser numérico');
        }
        chart[atk]![def] = mult.toDouble();
      });
    });
    return TypeChart(chart);
  }

  Map<String, Move> _parseMoves(Map<String, dynamic> json) {
    final out = <String, Move>{};
    for (final m in _mapList(json['moves'], 'moves.json.moves')) {
      final id = m['id'] as String?;
      if (id == null || id.isEmpty) {
        throw DataException('moves.json: golpe sem id');
      }
      final effects = <MoveEffect>[];
      final rawEffects = m['effects'];
      if (rawEffects is List) {
        for (final e in rawEffects) {
          if (e is! Map) {
            throw DataException('moves.json[$id].effects inválido');
          }
          final map = Map<String, dynamic>.from(e);
          final kind = map.remove('kind')?.toString();
          if (kind == null) {
            throw DataException('moves.json[$id]: efeito sem kind');
          }
          effects.add(MoveEffect(kind, map));
        }
      }

      Status? inflicts;
      var inflictChance = 0;
      StatKind? stat;
      var statDelta = 0;
      var targetSelf = false;
      var minHits = 1;
      var maxHits = 1;
      var highCrit = false;
      var recoil = 0;
      var drain = 0;

      for (final e in effects) {
        switch (e.kind) {
          case 'inflictStatus':
          case 'inflict':
            final name = e.stringParam('status');
            if (name != null) {
              for (final s in Status.values) {
                if (s.name == name) inflicts = s;
              }
            }
            inflictChance = e.intParam('chance', 100);
          case 'statStage':
            final name = e.stringParam('stat');
            if (name != null) {
              for (final s in StatKind.values) {
                if (s.name == name) stat = s;
              }
            }
            statDelta = e.intParam('delta');
            targetSelf = (e.stringParam('target') ?? 'target') == 'self';
          case 'multiHit':
            minHits = e.intParam('min', 2);
            maxHits = e.intParam('max', 5);
          case 'highCrit':
            highCrit = true;
          case 'recoil':
            recoil = e.intParam('percent');
          case 'drain':
            drain = e.intParam('percent');
        }
      }

      final type = _type(m['type'], 'moves.json[$id].type');
      final power = (m['power'] as num?)?.toInt() ?? 0;
      final declared =
          MoveCategoryX.fromId((m['category'] as String?) ?? 'physical');
      final category = declared;

      out[id] = Move(
        id: id,
        name: (m['name'] as String?) ?? id,
        type: type,
        category: category,
        power: power,
        accuracy: (m['accuracy'] as num?)?.toInt() ?? 100,
        pp: (m['pp'] as num?)?.toInt() ?? 1,
        priority: (m['priority'] as num?)?.toInt() ?? 0,
        effects: effects,
        anim: (m['anim'] as String?) ?? 'contact',
        inflicts: inflicts,
        inflictChance: inflictChance,
        stat: stat,
        statDelta: statDelta,
        targetSelf: targetSelf,
        minHits: minHits,
        maxHits: maxHits,
        highCrit: highCrit,
        recoil: recoil,
        drain: drain,
      );
    }
    return out;
  }

  Map<String, Item> _parseItems(Map<String, dynamic> json) {
    final out = <String, Item>{};
    for (final i in _mapList(json['items'], 'items.json.items')) {
      final id = i['id'] as String?;
      if (id == null || id.isEmpty) {
        throw DataException('items.json: item sem id');
      }
      final effect = i['effect'];
      out[id] = Item(
        id: id,
        name: (i['name'] as String?) ?? id,
        desc: (i['desc'] as String?) ?? '',
        category: (i['category'] as String?) ?? 'misc',
        pocket: (i['pocket'] as String?) ?? 'items',
        price: (i['price'] as num?)?.toInt() ?? 0,
        effect: effect is Map ? Map<String, dynamic>.from(effect) : const {},
      );
    }
    return out;
  }

  Map<String, Ability> _parseAbilities(Map<String, dynamic> json) {
    final out = <String, Ability>{};
    final owners = <String, String>{};
    for (final a in _mapList(json['abilities'], 'abilities.json.abilities')) {
      final id = a['id'] as String?;
      if (id == null || id.isEmpty) {
        throw DataException('abilities.json: habilidade sem id');
      }
      if (out.containsKey(id)) {
        throw DataException('abilities.json: habilidade duplicada "$id"');
      }
      final rawEffect = a['effect'];
      if (rawEffect is! Map) {
        throw DataException('abilities.json[$id].effect deve ser um objeto');
      }
      final params = Map<String, dynamic>.from(rawEffect);
      final kind = params.remove('kind')?.toString() ?? '';
      if (kind.isEmpty) {
        throw DataException('abilities.json[$id]: efeito sem kind');
      }
      final species = <String>[];
      final rawSpecies = a['species'];
      if (rawSpecies is List) {
        for (final s in rawSpecies) {
          final sid = s.toString();
          final previous = owners[sid];
          if (previous != null) {
            throw DataException(
                'abilities.json: "$sid" já pertence a "$previous"');
          }
          owners[sid] = id;
          species.add(sid);
        }
      }
      out[id] = Ability(
        id: id,
        name: (a['name'] as String?) ?? id,
        desc: (a['desc'] as String?) ?? '',
        kind: kind,
        params: params,
        species: species,
      );
    }
    return out;
  }

  Map<String, Species> _parseSpecies(
    Map<String, dynamic> json,
    Map<String, Move> moves,
    Map<String, Ability> abilities,
  ) {
    final owners = <String, String>{
      for (final a in abilities.values)
        for (final s in a.species) s: a.id,
    };
    final out = <String, Species>{};
    for (final s in _mapList(json['species'], 'species.json.species')) {
      final id = s['id'] as String?;
      if (id == null || id.isEmpty) {
        throw DataException('species.json: espécie sem id');
      }
      final rawTypes = s['types'];
      if (rawTypes is! List || rawTypes.isEmpty) {
        throw DataException(
            'species.json[$id].types deve ser uma lista não vazia');
      }
      final types = [
        for (final t in rawTypes) _type(t, 'species.json[$id].types')
      ];

      final learnset = <Learn>[];
      final rawLearn = s['learnset'];
      if (rawLearn is List) {
        for (final l in rawLearn) {
          if (l is! Map) {
            throw DataException('species.json[$id].learnset inválido');
          }
          final move = l['move'] as String?;
          if (move == null || !moves.containsKey(move)) {
            throw DataException('species.json[$id]: golpe "$move" não existe');
          }
          learnset.add(Learn((l['level'] as num?)?.toInt() ?? 1, move));
        }
      }

      final evolutions = <Evolution>[];
      final rawEvolutions = s['evolutions'];
      if (rawEvolutions is List) {
        for (final e in rawEvolutions) {
          if (e is! Map) {
            throw DataException('species.json[$id].evolutions inválido');
          }
          evolutions.add(Evolution(
            method: EvoMethodX.fromId((e['method'] as String?) ?? 'level'),
            to: (e['to'] as String?) ?? '',
            level: (e['level'] as num?)?.toInt() ?? 0,
            item: e['item'] as String?,
          ));
        }
      }

      out[id] = Species(
        id: id,
        name: (s['name'] as String?) ?? id,
        types: types,
        hp: (s['hp'] as num?)?.toInt() ?? 1,
        atk: (s['atk'] as num?)?.toInt() ?? 1,
        def: (s['def'] as num?)?.toInt() ?? 1,
        spd: (s['spd'] as num?)?.toInt() ?? 1,
        special:
            (s['special'] as num?)?.toInt() ?? (s['spc'] as num?)?.toInt() ?? 1,
        xpYield: (s['xpYield'] as num?)?.toInt() ?? 1,
        captureRate: (s['captureRate'] as num?)?.toInt() ?? 255,
        growth: GrowthX.fromId((s['growth'] as String?) ?? 'medium'),
        rarity: RarityX.fromId((s['rarity'] as String?) ?? 'common'),
        learnset: learnset,
        evolutions: evolutions,
        ability: owners[id] ?? '',
        height: (s['height'] as num?)?.toDouble() ?? 0,
        weight: (s['weight'] as num?)?.toDouble() ?? 0,
        category: (s['category'] as String?) ?? '',
        description: (s['description'] as String?) ?? '',
      );
    }

    // Valida referências cruzadas de habilidades.
    for (final a in abilities.values) {
      for (final sid in a.species) {
        if (!out.containsKey(sid)) {
          throw DataException(
              'abilities.json[${a.id}]: espécie "$sid" não existe');
        }
      }
    }

    // Segunda passada: valida evoluções e itens de pedra.
    for (final sp in out.values) {
      for (final evo in sp.evolutions) {
        if (evo.to.isEmpty || !out.containsKey(evo.to)) {
          throw DataException(
              'species.json[${sp.id}]: evolução para "${evo.to}" não existe');
        }
      }
    }
    return out;
  }

  Map<String, TrainerDef> _parseTrainers(
    Map<String, dynamic> json,
    Map<String, Species> species,
  ) {
    final out = <String, TrainerDef>{};
    for (final t in _mapList(json['trainers'], 'trainers.json.trainers')) {
      final id = t['id'] as String?;
      if (id == null || id.isEmpty) {
        throw DataException('trainers.json: treinador sem id');
      }
      final team = <TrainerMon>[];
      final rawTeam = t['team'];
      if (rawTeam is List) {
        for (final mon in rawTeam) {
          if (mon is! Map) {
            throw DataException('trainers.json[$id].team inválido');
          }
          final sp = (mon['species'] as String?) ?? '';
          if (sp != 'rivalStarter' && !species.containsKey(sp)) {
            throw DataException('trainers.json[$id]: espécie "$sp" não existe');
          }
          team.add(TrainerMon(sp, (mon['level'] as num?)?.toInt() ?? 1));
        }
      }
      out[id] = TrainerDef(
        id: id,
        name: (t['name'] as String?) ?? id,
        trainerClass: (t['class'] as String?) ?? '',
        sprite: (t['sprite'] as String?) ?? '',
        sight: (t['sight'] as num?)?.toInt() ?? 0,
        moneyBonus: (t['moneyBonus'] as num?)?.toInt() ?? 20,
        badge: (t['badge'] as num?)?.toInt(),
        lines: _stringList(t['lines'] ?? const [], 'trainers.json[$id].lines'),
        afterLines: _stringList(
            t['afterLines'] ?? const [], 'trainers.json[$id].afterLines'),
        team: team,
      );
    }
    return out;
  }

  Map<String, EncounterTable> _parseEncounters(
    Map<String, dynamic> json,
    Map<String, Species> species,
  ) {
    final out = <String, EncounterTable>{};
    final raw = json['encounters'];
    if (raw is! Map) {
      throw DataException('encounters.json: campo encounters ausente');
    }
    raw.forEach((id, value) {
      if (value is! Map) {
        throw DataException('encounters.json[$id] deve ser um objeto');
      }
      final slots = <EncounterSlot>[];
      final rawSlots = value['slots'];
      if (rawSlots is List) {
        for (final s in rawSlots) {
          if (s is! Map) {
            throw DataException('encounters.json[$id].slots inválido');
          }
          final sp = (s['species'] as String?) ?? '';
          final speciesDef = species[sp];
          if (speciesDef == null) {
            throw DataException(
                'encounters.json[$id]: espécie "$sp" não existe');
          }
          final minLevel = (s['min'] as num?)?.toInt() ?? 1;
          final maxLevel = (s['max'] as num?)?.toInt() ?? 1;
          if (minLevel < 1 || maxLevel < minLevel) {
            throw DataException(
                'encounters.json[$id]: níveis inválidos ($minLevel..$maxLevel)');
          }
          final weight =
              (s['weight'] as num?)?.toInt() ?? speciesDef.rarity.baseWeight;
          if (weight <= 0) {
            throw DataException(
                'encounters.json[$id]: peso inválido para "$sp" ($weight)');
          }
          slots.add(EncounterSlot(
            species: sp,
            minLevel: minLevel,
            maxLevel: maxLevel,
            weight: weight,
          ));
        }
      }
      if (slots.isNotEmpty && slots.fold(0, (sum, s) => sum + s.weight) <= 0) {
        throw DataException(
            'encounters.json[$id]: soma dos pesos precisa ser > 0');
      }
      final requiresBadges = (value['requiresBadges'] as num?)?.toInt() ?? 0;
      if (requiresBadges < 0 || requiresBadges > 8) {
        throw DataException(
            'encounters.json[$id]: requiresBadges deve ficar entre 0 e 8');
      }
      out[id.toString()] = EncounterTable(
        id: id.toString(),
        rate: (value['rate'] as num?)?.toInt() ?? 0,
        slots: slots,
        requiresFlag: (value['requiresFlag'] as String?)?.trim().isEmpty ?? true
            ? null
            : value['requiresFlag'] as String,
        requiresBadges: requiresBadges,
      );
    });
    return out;
  }

  Map<String, ShopDef> _parseShops(
      Map<String, dynamic> json, Map<String, Item> items) {
    final out = <String, ShopDef>{};
    final raw = json['shops'];
    if (raw is! Map) throw DataException('shops.json: campo shops ausente');
    raw.forEach((id, value) {
      if (value is! Map) {
        throw DataException('shops.json[$id] deve ser um objeto');
      }
      final entries = <ShopEntry>[];
      final rawItems = value['items'];
      if (rawItems is List) {
        for (final e in rawItems) {
          if (e is! Map) throw DataException('shops.json[$id].items inválido');
          final itemId = (e['item'] as String?) ?? '';
          if (!items.containsKey(itemId)) {
            throw DataException('shops.json[$id]: item "$itemId" não existe');
          }
          entries.add(ShopEntry(
            itemId,
            (e['price'] as num?)?.toInt() ?? items[itemId]!.price,
            minBadges: (e['minBadges'] as num?)?.toInt() ?? 0,
            flag: e['flag'] as String?,
          ));
        }
      }
      out[id.toString()] = ShopDef(
        id: id.toString(),
        name: (value['name'] as String?) ?? id.toString(),
        entries: entries,
      );
    });
    return out;
  }

  Map<String, TmDef> _parseTms(
    Map<String, dynamic> json,
    Map<String, Move> moves,
    Map<String, Item> items,
  ) {
    final out = <String, TmDef>{};
    for (final t in _mapList(json['tms'], 'tms.json.tms')) {
      final id = t['id'] as String?;
      if (id == null || id.isEmpty) throw DataException('tms.json: TM sem id');
      final move = (t['move'] as String?) ?? '';
      final item = (t['item'] as String?) ?? '';
      if (!moves.containsKey(move)) {
        throw DataException('tms.json[$id]: golpe "$move" não existe');
      }
      if (!items.containsKey(item)) {
        throw DataException('tms.json[$id]: item "$item" não existe');
      }
      out[id] = TmDef(
        id: id,
        move: move,
        item: item,
        hm: t['hm'] == true,
      );
    }
    return out;
  }
}
