/// Adaptador dos JSON crus de `assets/data/gen1/` para os tipos do runtime.
///
/// Os arquivos crus espelham o pret/pokered (nomes em MAIÚSCULAS, espécies por
/// número da Pokédex, efeitos por rotina). Este adaptador converte para o
/// formato usado pelo jogo (ids em `snake_case`, tipos minúsculos, curvas e
/// evoluções do runtime) **sem** trocar o carregador atual.
library;

import 'dart:ui' show Color;

import 'models.dart';

/// Classe de treinador de `trainers.json` com as parties prontas.
///
/// A `parties` é indexada pelo `wTrainerNo` do Red (0-based aqui) e referencia
/// espécies por slug; os eventos que escolhem uma party ficam em
/// [Gen1TrainerEvent] quando o mapeamento de mapa/script existir.
class Gen1TrainerClass {
  final String id;
  final int number;
  final String name;
  final int baseMoney;
  final List<List<TrainerMon>> parties;
  final List<int> moveChoiceMods;
  final String aiRoutine;
  final int aiUses;

  /// Paleta de 4 tons do retrato no modo COR (`trainer_colors.json`).
  final List<Color>? palette;

  const Gen1TrainerClass({
    required this.id,
    required this.number,
    required this.name,
    required this.baseMoney,
    required this.parties,
    required this.moveChoiceMods,
    required this.aiRoutine,
    required this.aiUses,
    this.palette,
  });

  /// Retrato nativo de `gfx/trainers/` (56×56) pela ordem da classe.
  String get portraitAsset => trainerPortraitAsset(number);
}

/// Caminho do retrato nativo da classe de treinador [number] (1…47).
String trainerPortraitAsset(int number) =>
    'assets/images/trainers/${number.toString().padLeft(3, '0')}.png';

/// Evento de treinador de `trainer_dialogue.json`.
///
/// Cada página do roteiro vira uma string com as quebras de linha originais
/// (linhas unidas por `\n`). A classe/party ainda depende do mapa/objeto.
class Gen1TrainerEvent {
  final String event;
  final String map;
  final String mapId;
  final String header;
  final int sight;
  final List<String> before;
  final List<String> end;
  final List<String> after;

  const Gen1TrainerEvent({
    required this.event,
    required this.map,
    required this.mapId,
    required this.header,
    required this.sight,
    required this.before,
    required this.end,
    required this.after,
  });
}

/// Treinador posicionado num objeto de mapa (`trainer_instances.json`).
///
/// [party] é o `wTrainerNo` do Red (1-based) dentro de
/// [Gen1TrainerClass.parties]; [event]/falas ficam nulos nos treinadores
/// especiais (líderes, rivais) que não usam `TrainerHeader`.
class Gen1TrainerInstance {
  final String map;
  final String mapId;
  final int x;
  final int y;
  final String sprite;
  final String text;
  final String trainerClass;
  final int party;
  final String? event;
  final int? sight;
  final List<String> before;
  final List<String> end;
  final List<String> after;

  const Gen1TrainerInstance({
    required this.map,
    required this.mapId,
    required this.x,
    required this.y,
    required this.sprite,
    required this.text,
    required this.trainerClass,
    required this.party,
    this.event,
    this.sight,
    this.before = const [],
    this.end = const [],
    this.after = const [],
  });
}

/// Conjunto de dados Gen 1 já convertido para o runtime.
class Gen1Data {
  final TypeChart typeChart;
  final Map<String, Move> moves;
  final Map<String, Item> items;
  final Map<String, Species> species;
  final Map<String, SpeciesRarity> rarityInfo;
  final Map<String, EncounterTable> encounters;
  final Map<String, EncounterTable> encountersBlue;
  final Map<String, FishingRodDef> fishing;
  final Map<String, ShopDef> shops;
  final Map<String, TmDef> tms;
  final Map<String, Gen1TrainerClass> trainerClasses;
  final List<Gen1TrainerEvent> trainerEvents;
  final List<Gen1TrainerInstance> trainerInstances;

  const Gen1Data({
    required this.typeChart,
    required this.moves,
    required this.items,
    required this.species,
    this.rarityInfo = const {},
    this.encounters = const {},
    this.encountersBlue = const {},
    this.fishing = const {},
    this.shops = const {},
    this.tms = const {},
    this.trainerClasses = const {},
    this.trainerEvents = const [],
    this.trainerInstances = const [],
  });
}

/// Converte os dicionários decodificados de `assets/data/gen1/*.json`.
class Gen1DataAdapter {
  const Gen1DataAdapter._();

  static Gen1Data build({
    required Map<String, dynamic> types,
    required Map<String, dynamic> moves,
    required Map<String, dynamic> items,
    required Map<String, dynamic> species,
    Map<String, dynamic>? wild,
    Map<String, dynamic>? wildBlue,
    Map<String, dynamic>? fishing,
    Map<String, dynamic>? marts,
    Map<String, dynamic>? trainers,
    Map<String, dynamic>? dialogue,
    Map<String, dynamic>? instances,
    Map<String, dynamic>? textPt,
    Map<String, dynamic>? itemsPt,
    Map<String, dynamic>? speciesColors,
    Map<String, dynamic>? trainerColors,
    Map<String, dynamic>? rarity,
  }) {
    final chart = parseTypes(types);
    final parsedMoves = parseMoves(moves, textPt: textPt);
    final parsedItems = parseItems(items, itemsPt: itemsPt, textPt: textPt);
    final numericIds = _numericItemIds(items);
    final speciesPalettes = _speciesPalettes(speciesColors);
    final parsedRarity =
        rarity == null ? const <String, SpeciesRarity>{} : parseRarity(rarity);
    final parsedSpecies = parseSpecies(
      species,
      parsedMoves,
      textPt: textPt,
      palettesByDex: speciesPalettes.$1,
      shinyByDex: speciesPalettes.$2,
      rarityBySlug: {
        for (final entry in parsedRarity.entries) entry.key: entry.value.rarity,
      },
    );
    if (rarity != null &&
        (parsedRarity.length != parsedSpecies.length ||
            parsedRarity.keys
                .any((slug) => !parsedSpecies.containsKey(slug)))) {
      throw const FormatException(
        'rarity.json: espécies não correspondem a species.json',
      );
    }
    final dexToSlug = _dexToSlug(species);
    final trainerPalettes = _trainerPalettes(trainerColors);
    _validate(parsedSpecies, parsedMoves, parsedItems);
    final parsedClasses = trainers == null
        ? const <String, Gen1TrainerClass>{}
        : parseTrainerClasses(
            trainers,
            dexToSlug,
            textPt: textPt,
            palettes: trainerPalettes,
          );
    final parsedEvents = dialogue == null
        ? const <Gen1TrainerEvent>[]
        : parseTrainerEvents(dialogue, textPt: textPt);
    _validateTrainers(parsedClasses, parsedSpecies, parsedEvents);
    final parsedInstances = instances == null
        ? const <Gen1TrainerInstance>[]
        : parseTrainerInstances(
            instances,
            parsedClasses,
            {for (final event in parsedEvents) event.event},
          );
    return Gen1Data(
      typeChart: chart,
      moves: parsedMoves,
      items: parsedItems,
      species: parsedSpecies,
      rarityInfo: parsedRarity,
      encounters: wild == null ? const {} : parseEncounters(wild, species),
      encountersBlue:
          wildBlue == null ? const {} : parseEncounters(wildBlue, species),
      fishing: fishing == null ? const {} : parseFishing(fishing, species),
      shops:
          marts == null ? const {} : parseShops(marts, parsedItems, numericIds),
      tms: parseTms(parsedItems, parsedMoves),
      trainerClasses: parsedClasses,
      trainerEvents: parsedEvents,
      trainerInstances: parsedInstances,
    );
  }

  /// Tabela 15×15 a partir de `types.json` (fatores 20/5/0 viram 2/0.5/0).
  static TypeChart parseTypes(Map<String, dynamic> json) {
    final chart = <ElementType, Map<ElementType, double>>{
      for (final t in ElementType.values)
        t: {for (final d in ElementType.values) d: 1.0},
    };
    final raw = json['matchups'];
    if (raw is! List) {
      throw const FormatException('types.json: matchups ausente');
    }
    for (final entry in raw) {
      if (entry is! Map) {
        throw const FormatException('types.json: matchup inválido');
      }
      final attacker = _type(entry['attacker']);
      final defender = _type(entry['defender']);
      final factor = (entry['factor'] as num?)?.toInt() ?? 10;
      chart[attacker]![defender] = factor / 10;
    }
    return TypeChart(chart);
  }

  /// Golpes de `moves.json`; o id é o símbolo em minúsculas.
  static Map<String, Move> parseMoves(
    Map<String, dynamic> json, {
    Map<String, dynamic>? textPt,
  }) {
    final out = <String, Move>{};
    final raw = json['moves'];
    if (raw is! List) throw const FormatException('moves.json: moves ausente');
    final names = textPt?['moveNames'];
    for (final entry in raw) {
      if (entry is! Map) {
        throw const FormatException('moves.json: golpe inválido');
      }
      final key = entry['key'] as String?;
      if (key == null || key.isEmpty) {
        throw const FormatException('moves.json: golpe sem key');
      }
      final id = key.toLowerCase();
      final effects = _effects(entry['effects']);
      out[id] = Move(
        id: id,
        name: (names is Map ? names[key] as String? : null) ??
            (entry['name'] as String?) ??
            key,
        type: _type(entry['type']),
        category: MoveCategoryX.fromId(
          (entry['category'] as String?) ?? 'physical',
        ),
        power: (entry['power'] as num?)?.toInt() ?? 0,
        accuracy: (entry['accuracy'] as num?)?.toInt() ?? 100,
        pp: (entry['pp'] as num?)?.toInt() ?? 1,
        priority: (entry['priority'] as num?)?.toInt() ?? 0,
        effects: effects,
        anim: (entry['anim'] as String?) ?? 'contact',
        effectId: (entry['effect'] ?? entry['effectId'])?.toString(),
        inflicts: _inflicts(effects),
        inflictChance: _inflictChance(effects),
        stat: _stat(effects),
        statDelta: _statDelta(effects),
        targetSelf: _targetSelf(effects),
        minHits: _intParam(effects, 'multiHit', 'min', 1),
        maxHits: _intParam(effects, 'multiHit', 'max', 1),
        highCrit: (entry['highCrit'] as bool?) ?? false,
        recoil: _intParam(effects, 'recoil', 'percent', 0),
        drain: _intParam(effects, 'drain', 'percent', 0),
      );
    }
    return out;
  }

  /// Itens de `items.json`, incluindo as máquinas TM/HM.
  static Map<String, Item> parseItems(
    Map<String, dynamic> json, {
    Map<String, dynamic>? itemsPt,
    Map<String, dynamic>? textPt,
  }) {
    final out = <String, Item>{};
    final translated = itemsPt?['items'];
    final moveNames = textPt?['moveNames'];
    final rawItems = json['items'];
    if (rawItems is List) {
      for (final entry in rawItems) {
        if (entry is! Map) {
          throw const FormatException('items.json: item inválido');
        }
        final key = entry['key'] as String?;
        if (key == null || key.isEmpty) {
          throw const FormatException('items.json: item sem key');
        }
        final tr = translated is Map ? translated[key] : null;
        out[key.toLowerCase()] = Item(
          id: key.toLowerCase(),
          name: (tr is Map ? tr['name'] as String? : null) ??
              (entry['name'] as String?) ??
              key,
          desc: (tr is Map ? tr['desc'] as String? : null) ??
              (entry['desc'] as String?) ??
              '',
          category: (entry['category'] as String?) ?? 'misc',
          pocket: (entry['pocket'] as String?) ?? 'items',
          price: (entry['price'] as num?)?.toInt() ?? 0,
          effect: _map(entry['effect']),
        );
      }
    }
    final rawMachines = json['machines'];
    if (rawMachines is List) {
      for (final entry in rawMachines) {
        if (entry is! Map) {
          throw const FormatException('items.json: máquina inválida');
        }
        final key = entry['key'] as String?;
        if (key == null || key.isEmpty) {
          throw const FormatException('items.json: máquina sem key');
        }
        final move = entry['move'] as String?;
        if (move == null || move.isEmpty) {
          throw FormatException('items.json[$key]: máquina sem move');
        }
        final effect = _map(entry['effect']);
        effect['move'] = move.toLowerCase();
        final moveName =
            moveNames is Map ? (moveNames[move] as String?) ?? move : move;
        out[key.toLowerCase()] = Item(
          id: key.toLowerCase(),
          name: key,
          desc: (entry['desc'] as String?) ??
              'Ensina o golpe $moveName a uma criatura.',
          category: (entry['category'] as String?) ?? 'tm',
          pocket: (entry['pocket'] as String?) ?? 'tms',
          price: (entry['price'] as num?)?.toInt() ?? 0,
          effect: effect,
        );
      }
    }
    return out;
  }

  /// Espécies de `species.json`, com stats planos e ids em `snake_case`.
  static (Map<int, List<Color>>, Map<int, List<Color>>) _speciesPalettes(
    Map<String, dynamic>? json,
  ) {
    final normal = <int, List<Color>>{};
    final shiny = <int, List<Color>>{};
    if (json == null) return (normal, shiny);
    final raw = json['species'];
    if (raw is! List) {
      throw const FormatException('species_colors.json: species ausente');
    }
    for (final entry in raw) {
      if (entry is! Map) {
        throw const FormatException('species_colors.json: entrada inválida');
      }
      final dex = (entry['dex'] as num?)?.toInt();
      final colors = _colors(entry['colors'], 'species_colors.json');
      if (dex == null || colors == null) {
        throw const FormatException(
          'species_colors.json: espécie sem dex/cores',
        );
      }
      normal[dex] = colors;
      final shinyColors = _colors(entry['shiny'], 'species_colors.json');
      if (shinyColors != null) shiny[dex] = shinyColors;
    }
    return (normal, shiny);
  }

  static Map<String, List<Color>> _trainerPalettes(
    Map<String, dynamic>? json,
  ) {
    final out = <String, List<Color>>{};
    if (json == null) return out;
    final raw = json['trainers'];
    if (raw is! List) {
      throw const FormatException('trainer_colors.json: trainers ausente');
    }
    for (final entry in raw) {
      if (entry is! Map) {
        throw const FormatException('trainer_colors.json: entrada inválida');
      }
      final id = (entry['class'] as String?)?.toLowerCase();
      final colors = _colors(entry['colors'], 'trainer_colors.json');
      if (id == null || id.isEmpty || colors == null) {
        throw const FormatException(
          'trainer_colors.json: classe sem id/cores',
        );
      }
      out[id] = colors;
    }
    return out;
  }

  static List<Color>? _colors(Object? raw, String source) {
    if (raw == null) return null;
    if (raw is! List || raw.length != 4) {
      throw FormatException('$source: paleta deve ter 4 cores');
    }
    final out = <Color>[];
    for (final value in raw) {
      if (value is! String) {
        throw FormatException('$source: cor inválida "$value"');
      }
      final hex = value.startsWith('#') ? value.substring(1) : value;
      if (hex.length != 6) {
        throw FormatException('$source: cor inválida "$value"');
      }
      final rgb = int.tryParse(hex, radix: 16);
      if (rgb == null) {
        throw FormatException('$source: cor inválida "$value"');
      }
      out.add(Color(0xFF000000 | rgb));
    }
    return out;
  }

  static Map<String, Species> parseSpecies(
    Map<String, dynamic> json,
    Map<String, Move> moves, {
    Map<String, dynamic>? textPt,
    Map<int, List<Color>> palettesByDex = const {},
    Map<int, List<Color>> shinyByDex = const {},
    Map<String, Rarity> rarityBySlug = const {},
  }) {
    final out = <String, Species>{};
    final dexText = textPt?['dexText'];
    final raw = json['species'];
    if (raw is! List) {
      throw const FormatException('species.json: species ausente');
    }
    for (final entry in raw) {
      if (entry is! Map) {
        throw const FormatException('species.json: espécie inválida');
      }
      final slug = entry['slug'] as String?;
      if (slug == null || slug.isEmpty) {
        throw const FormatException('species.json: espécie sem slug');
      }
      final dex = _map(entry['dex']);
      final stats = _map(entry['baseStats']);

      final learnset = <Learn>[];
      final rawLearn = entry['learnset'];
      if (rawLearn is List) {
        for (final learn in rawLearn) {
          if (learn is! Map) {
            throw FormatException('species.json[$slug].learnset inválido');
          }
          final move = learn['move'] as String?;
          if (move == null) {
            throw FormatException('species.json[$slug]: learnset sem golpe');
          }
          learnset.add(
            Learn((learn['level'] as num?)?.toInt() ?? 1, move.toLowerCase()),
          );
        }
      }

      final evolutions = <Evolution>[];
      final rawEvos = entry['evolutions'];
      if (rawEvos is List) {
        for (final evo in rawEvos) {
          if (evo is! Map) {
            throw FormatException('species.json[$slug].evolutions inválido');
          }
          final method = (evo['method'] as String?)?.toLowerCase() ?? 'level';
          final to = (evo['species'] as String?)?.toLowerCase();
          if (to == null || to.isEmpty) {
            throw FormatException('species.json[$slug]: evolução sem alvo');
          }
          final item = evo['item'] as String?;
          evolutions.add(
            Evolution(
              method: EvoMethodX.fromId(_evoMethod(method)),
              to: to,
              level: (evo['level'] as num?)?.toInt() ?? 0,
              item: item?.toLowerCase(),
            ),
          );
        }
      }

      final types = <ElementType>[];
      for (final t in (entry['types'] as List? ?? const [])) {
        final type = _type(t);
        if (!types.contains(type)) types.add(type);
      }
      if (types.isEmpty) {
        throw FormatException('species.json[$slug]: sem tipos');
      }

      final feet = (dex['heightFeet'] as num?)?.toInt() ?? 0;
      final inches = (dex['heightInches'] as num?)?.toInt() ?? 0;
      final tenthsLb = (dex['weightTenthsLb'] as num?)?.toInt() ?? 0;
      final heightMeters = (feet * 12 + inches) * 0.0254;
      final weightKg = (tenthsLb / 10) * 0.45359237;

      final rawTmhm = entry['tmhm'];
      final tmhm = rawTmhm is List
          ? [for (final m in rawTmhm) m.toString().toLowerCase()]
          : null;

      final ptDex = dexText is Map ? dexText['${entry['dexNumber']}'] : null;
      final description = _description(ptDex);
      out[slug] = Species(
        id: slug,
        name: (entry['name'] as String?) ?? slug,
        types: types,
        hp: (stats['hp'] as num?)?.toInt() ?? 1,
        atk: (stats['attack'] as num?)?.toInt() ?? 1,
        def: (stats['defense'] as num?)?.toInt() ?? 1,
        spd: (stats['speed'] as num?)?.toInt() ?? 1,
        special: (stats['special'] as num?)?.toInt() ?? 1,
        xpYield: (entry['baseExp'] as num?)?.toInt() ?? 1,
        captureRate: (entry['catchRate'] as num?)?.toInt() ?? 255,
        growth: GrowthX.fromId(
          ((entry['growthRate'] as String?) ?? 'MEDIUM_FAST').toLowerCase(),
        ),
        rarity: rarityBySlug[slug] ?? Rarity.common,
        learnset: learnset,
        evolutions: evolutions,
        tmhm: tmhm,
        dex: (entry['dexNumber'] as num?)?.toInt() ?? 0,
        height: _round(heightMeters),
        weight: _round(weightKg),
        category: (dex['category'] as String?) ?? '',
        description:
            description.isEmpty ? _description(dex['textPages']) : description,
        palette: palettesByDex[entry['dexNumber']],
        shinyPalette: shinyByDex[entry['dexNumber']],
      );
    }
    return out;
  }

  /// Raridade e fontes de obtenção de `rarity.json`.
  static Map<String, SpeciesRarity> parseRarity(Map<String, dynamic> json) {
    final raw = json['species'];
    if (raw is! Map) {
      throw const FormatException('rarity.json: species ausente');
    }
    const kinds = {
      'wild',
      'fishing',
      'starter',
      'gift',
      'static',
      'event',
      'trade',
      'prize',
      'evolution',
    };
    final out = <String, SpeciesRarity>{};
    for (final entry in raw.entries) {
      final slug = entry.key.toString();
      if (slug.isEmpty) {
        throw const FormatException('rarity.json: espécie sem slug');
      }
      if (entry.value is! Map) {
        throw FormatException('rarity.json[$slug]: entrada inválida');
      }
      final info = Map<String, dynamic>.from(entry.value as Map);
      final rarityId = info['rarity']?.toString();
      if (rarityId == null) {
        throw FormatException('rarity.json[$slug]: raridade ausente');
      }
      final Rarity rarity;
      try {
        rarity = RarityX.fromId(rarityId);
      } on ArgumentError {
        throw FormatException('rarity.json[$slug]: raridade "$rarityId"');
      }
      final rawChance = info['maxChance'];
      double? maxChance;
      if (rawChance != null) {
        if (rawChance is! num ||
            !rawChance.isFinite ||
            rawChance < 0 ||
            rawChance > 1) {
          throw FormatException('rarity.json[$slug]: maxChance inválido');
        }
        maxChance = rawChance.toDouble();
      }
      final reasons = <String>[];
      final rawReasons = info['reasons'];
      if (rawReasons is List) {
        for (final reason in rawReasons) {
          if (reason is! String || reason.isEmpty) {
            throw FormatException('rarity.json[$slug]: reason inválido');
          }
          reasons.add(reason);
        }
      } else if (rawReasons != null) {
        throw FormatException('rarity.json[$slug]: reasons inválido');
      }
      final sources = <HabitatSource>[];
      final rawSources = info['sources'];
      if (rawSources is List) {
        for (final rawSource in rawSources) {
          if (rawSource is! Map) {
            throw FormatException('rarity.json[$slug]: fonte inválida');
          }
          final source = Map<String, dynamic>.from(rawSource);
          final kind = source['kind']?.toString() ?? '';
          if (!kinds.contains(kind)) {
            throw FormatException(
              'rarity.json[$slug]: kind de fonte "$kind" inválido',
            );
          }
          final method = source['method']?.toString();
          if (kind == 'wild' && (method != 'grass' && method != 'water')) {
            throw FormatException(
              'rarity.json[$slug]: método selvagem inválido "$method"',
            );
          }
          if (kind == 'fishing' &&
              (method != 'old_rod' &&
                  method != 'good_rod' &&
                  method != 'super_rod')) {
            throw FormatException(
              'rarity.json[$slug]: método de pesca inválido "$method"',
            );
          }
          final mapId = source['mapId']?.toString();
          if ((kind == 'wild' || kind == 'static' || kind == 'event') &&
              (mapId == null || mapId.isEmpty)) {
            throw FormatException(
              'rarity.json[$slug]: fonte $kind sem mapId',
            );
          }
          final rawLevel = source['level'];
          int? level;
          if (rawLevel != null) {
            if (rawLevel is! num || rawLevel < 1 || rawLevel > 100) {
              throw FormatException('rarity.json[$slug]: nível inválido');
            }
            level = rawLevel.toInt();
          }
          final version = source['version']?.toString();
          if (version != null && version != 'red' && version != 'blue') {
            throw FormatException('rarity.json[$slug]: versão inválida');
          }
          final from = source['from']?.toString();
          if (kind == 'evolution' && (from == null || from.isEmpty)) {
            throw FormatException(
              'rarity.json[$slug]: evolução sem origem',
            );
          }
          sources.add(
            HabitatSource(
              kind: kind,
              method: method,
              mapId: mapId,
              level: level,
              version: version,
              from: from,
              item: source['item']?.toString(),
              giveSpecies: source['giveSpecies']?.toString(),
              tradeId: source['tradeId']?.toString(),
              postgame: source['postgame'] == true,
              note: source['note']?.toString(),
              eventFlag: source['eventFlag']?.toString(),
            ),
          );
        }
      } else if (rawSources != null) {
        throw FormatException('rarity.json[$slug]: sources inválido');
      }
      out[slug] = SpeciesRarity(
        rarity: rarity,
        maxChance: maxChance,
        reasons: List.unmodifiable(reasons),
        sources: List.unmodifiable(sources),
      );
    }
    return out;
  }

  /// Tabelas de encontro por área (grama/água) de `wild.json`.
  ///
  /// Os pesos vêm de `data/wild/probabilities.asm` (10 slots somando 256);
  /// a área ganha o sufixo `_water` quando existe tabela de água.
  static Map<String, EncounterTable> parseEncounters(
    Map<String, dynamic> json,
    Map<String, dynamic> speciesJson,
  ) {
    final dexToSlug = _dexToSlug(speciesJson);

    final raw = json['maps'];
    if (raw is! List) throw const FormatException('wild.json: maps ausente');

    final out = <String, EncounterTable>{};
    for (final area in raw) {
      if (area is! Map) {
        throw const FormatException('wild.json: área inválida');
      }
      final key = area['key'] as String?;
      if (key == null || key.isEmpty) {
        throw const FormatException('wild.json: área sem key');
      }
      final baseId = key.toLowerCase();
      for (final method in const ['grass', 'water']) {
        final data = area[method];
        if (data is! Map) continue;
        final rate = (data['rate'] as num?)?.toInt() ?? 0;
        final rawSlots = data['slots'];
        if (rate <= 0 || rawSlots is! List || rawSlots.isEmpty) continue;
        final slots = <EncounterSlot>[];
        for (var i = 0; i < rawSlots.length; i++) {
          final slot = rawSlots[i];
          if (slot is! Map) {
            throw FormatException('wild.json[$key].$method: slot inválido');
          }
          final dex = (slot['species'] as num?)?.toInt();
          final slug = dexToSlug[dex];
          if (slug == null) {
            throw FormatException(
              'wild.json[$key].$method: espécie $dex desconhecida',
            );
          }
          final level = (slot['level'] as num?)?.toInt() ?? 1;
          slots.add(EncounterSlot(
            species: slug,
            minLevel: level,
            maxLevel: level,
            weight: i < _wildSlotWeights.length ? _wildSlotWeights[i] : 1,
          ));
        }
        final id = method == 'water' ? '${baseId}_water' : baseId;
        out[id] = EncounterTable(id: id, rate: rate, slots: slots);
      }
    }
    return out;
  }

  /// Tabelas de pesca de `fishing.json` (Old/Good/Super Rod).
  static Map<String, FishingRodDef> parseFishing(
    Map<String, dynamic> json,
    Map<String, dynamic> speciesJson,
  ) {
    final dexToSlug = _dexToSlug(speciesJson);
    final raw = json['rods'];
    if (raw is! Map) {
      throw const FormatException('fishing.json: rods ausente');
    }
    List<FishingSlot> parseSlots(dynamic value, String where) {
      if (value is! List || value.isEmpty) {
        throw FormatException('fishing.json[$where]: slots ausente');
      }
      final out = <FishingSlot>[];
      for (final slot in value) {
        if (slot is! Map) {
          throw FormatException('fishing.json[$where]: slot inválido');
        }
        final dex = (slot['species'] as num?)?.toInt();
        final slug = dexToSlug[dex];
        if (slug == null) {
          throw FormatException(
            'fishing.json[$where]: espécie $dex desconhecida',
          );
        }
        final level = (slot['level'] as num?)?.toInt();
        if (level == null || level < 1 || level > 100) {
          throw FormatException('fishing.json[$where]: nível inválido');
        }
        out.add(FishingSlot(species: slug, level: level));
      }
      return out;
    }

    final out = <String, FishingRodDef>{};
    for (final entry in raw.entries) {
      final id = entry.key.toString();
      final data = entry.value;
      if (data is! Map) {
        throw FormatException('fishing.json[$id]: inválido');
      }
      final groups = <int, List<FishingSlot>>{};
      final rawGroups = data['groups'];
      if (rawGroups is Map) {
        for (final group in rawGroups.entries) {
          final number = int.tryParse(group.key.toString());
          if (number == null) {
            throw FormatException('fishing.json[$id]: grupo inválido');
          }
          groups[number] = parseSlots(group.value, '$id.groups.$number');
        }
      }
      final maps = <String, int>{};
      final rawMaps = data['maps'];
      if (rawMaps is Map) {
        for (final map in rawMaps.entries) {
          final group = (map.value as num?)?.toInt();
          if (group == null || groups[group] == null) {
            throw FormatException(
              'fishing.json[$id]: mapa ${map.key} aponta grupo inexistente',
            );
          }
          maps[map.key.toString()] = group;
        }
      }
      final slots = data['slots'] == null
          ? const <FishingSlot>[]
          : parseSlots(data['slots'], '$id.slots');
      if (id == 'super_rod') {
        if (groups.isEmpty || maps.isEmpty) {
          throw const FormatException('fishing.json[super_rod]: sem grupos');
        }
      } else if (slots.isEmpty) {
        throw FormatException('fishing.json[$id]: sem slots');
      }
      out[id] = FishingRodDef(
        id: id,
        biteRate: (data['biteRate'] as num?)?.toInt() ?? 0,
        slots: slots,
        groups: groups,
        mapGroups: maps,
      );
    }
    for (final id in const ['old_rod', 'good_rod', 'super_rod']) {
      if (!out.containsKey(id)) {
        throw FormatException('fishing.json: vara $id ausente');
      }
    }
    return out;
  }

  /// Lojas de `marts.json`; os preços vêm de `items.json`.
  ///
  /// As TMs do asm aparecem como `TM_DOUBLE_TEAM` + id numérico; por isso a
  /// resolução cai para [numericIds] quando a key não existe diretamente.
  static Map<String, ShopDef> parseShops(
    Map<String, dynamic> json,
    Map<String, Item> items,
    Map<int, String> numericIds,
  ) {
    final raw = json['marts'];
    if (raw is! List) throw const FormatException('marts.json: marts ausente');
    final out = <String, ShopDef>{};
    for (final entry in raw) {
      if (entry is! Map) {
        throw const FormatException('marts.json: loja inválida');
      }
      final key = entry['key'] as String?;
      if (key == null || key.isEmpty) {
        throw const FormatException('marts.json: loja sem key');
      }
      final id = key.toLowerCase();
      final entries = <ShopEntry>[];
      final rawItems = entry['items'];
      if (rawItems is List) {
        for (final sold in rawItems) {
          if (sold is! Map) {
            throw FormatException('marts.json[$key].items inválido');
          }
          final itemKey = sold['key'] as String?;
          if (itemKey == null || itemKey.isEmpty) {
            throw FormatException('marts.json[$key]: item sem key');
          }
          final numericId = (sold['id'] as num?)?.toInt();
          final itemId = itemKey.toLowerCase();
          final resolvedId = items.containsKey(itemId)
              ? itemId
              : (numericId == null ? null : numericIds[numericId]);
          if (resolvedId == null || !items.containsKey(resolvedId)) {
            throw FormatException(
              'marts.json[$key]: item "$itemId" não existe',
            );
          }
          final item = items[resolvedId]!;
          entries.add(ShopEntry(
            resolvedId,
            (sold['price'] as num?)?.toInt() ?? item.price,
          ));
        }
      }
      out[id] = ShopDef(
        id: id,
        name: (entry['name'] as String?) ?? key,
        entries: entries,
      );
    }
    return out;
  }

  /// Máquinas TM/HM de `items.json` como [TmDef] (id = item = `tm01`).
  static Map<String, TmDef> parseTms(
    Map<String, Item> items,
    Map<String, Move> moves,
  ) {
    final out = <String, TmDef>{};
    for (final item in items.values) {
      if (!item.isTm) continue;
      final move = item.effect['move'];
      if (move is! String || move.isEmpty) {
        throw FormatException('Item ${item.id}: máquina sem golpe');
      }
      if (!moves.containsKey(move)) {
        throw FormatException('Item ${item.id}: golpe "$move" não existe');
      }
      out[item.id] = TmDef(
        id: item.id,
        move: move,
        item: item.id,
        hm: item.effect['hm'] == true,
      );
    }
    return out;
  }

  /// Classes de `trainers.json`, com parties convertidas de dex para slug.
  ///
  /// `parties[i]` corresponde ao `wTrainerNo` `i+1` do Red; o evento que usa
  /// cada índice depende dos mapas/objetos e ainda não é resolvido aqui.
  static Map<String, Gen1TrainerClass> parseTrainerClasses(
    Map<String, dynamic> json,
    Map<int, String> dexToSlug, {
    Map<String, dynamic>? textPt,
    Map<String, List<Color>> palettes = const {},
  }) {
    final names = textPt?['trainerClassNames'];
    final raw = json['classes'];
    if (raw is! List) {
      throw const FormatException('trainers.json: classes ausente');
    }
    final out = <String, Gen1TrainerClass>{};
    for (final entry in raw) {
      if (entry is! Map) {
        throw const FormatException('trainers.json: classe inválida');
      }
      final key = entry['key'] as String?;
      if (key == null || key.isEmpty) {
        throw const FormatException('trainers.json: classe sem key');
      }
      final id = key.toLowerCase();
      final parties = <List<TrainerMon>>[];
      final rawParties = entry['parties'];
      if (rawParties is! List) {
        throw FormatException('trainers.json[$key]: parties ausente');
      }
      for (var p = 0; p < rawParties.length; p++) {
        final rawParty = rawParties[p];
        if (rawParty is! List) {
          throw FormatException('trainers.json[$key].parties[$p] inválida');
        }
        final party = <TrainerMon>[];
        for (final mon in rawParty) {
          if (mon is! Map) {
            throw FormatException(
                'trainers.json[$key].parties[$p]: mon inválido');
          }
          final dex = (mon['species'] as num?)?.toInt();
          final slug = dex == null ? null : dexToSlug[dex];
          if (slug == null) {
            throw FormatException(
              'trainers.json[$key].parties[$p]: espécie $dex desconhecida',
            );
          }
          party.add(TrainerMon(slug, (mon['level'] as num?)?.toInt() ?? 1));
        }
        parties.add(party);
      }
      final rawMods = entry['moveChoiceMods'];
      final mods = <int>[
        if (rawMods is List)
          for (final mod in rawMods)
            if (mod is num) mod.toInt(),
      ];
      final ai = _map(entry['ai']);
      out[id] = Gen1TrainerClass(
        id: id,
        number: (entry['id'] as num?)?.toInt() ?? 0,
        name: (names is Map ? names[key] as String? : null) ??
            (entry['name'] as String?) ??
            key,
        baseMoney: (entry['baseMoney'] as num?)?.toInt() ?? 0,
        parties: parties,
        moveChoiceMods: mods,
        aiRoutine: (ai['routine'] as String?) ?? '',
        aiUses: (ai['uses'] as num?)?.toInt() ?? 0,
        palette: palettes[id],
      );
    }
    return out;
  }

  /// Eventos de `trainer_dialogue.json` com as páginas de fala achatadas.
  static List<Gen1TrainerEvent> parseTrainerEvents(
    Map<String, dynamic> json, {
    Map<String, dynamic>? textPt,
  }) {
    final translated = textPt?['trainerDialogue'];
    final byEvent = <String, Map>{};
    if (translated is List) {
      for (final row in translated) {
        if (row is Map && row['event'] is String) {
          byEvent[row['event'] as String] = row;
        }
      }
    }
    final raw = json['trainers'];
    if (raw is! List) {
      throw const FormatException('trainer_dialogue.json: trainers ausente');
    }
    final out = <Gen1TrainerEvent>[];
    for (final entry in raw) {
      if (entry is! Map) {
        throw const FormatException('trainer_dialogue.json: evento inválido');
      }
      final event = entry['event'] as String?;
      final map = entry['map'] as String?;
      final header = entry['header'] as String?;
      if (event == null || event.isEmpty) {
        throw const FormatException('trainer_dialogue.json: evento sem event');
      }
      if (map == null || map.isEmpty || header == null || header.isEmpty) {
        throw FormatException('trainer_dialogue.json[$event]: origem ausente');
      }
      final pt = byEvent[event] ?? entry;
      out.add(Gen1TrainerEvent(
        event: event,
        map: map,
        mapId: _snake(map),
        header: header,
        sight: (entry['sight'] as num?)?.toInt() ?? 0,
        before: _flattenPages(pt['before'], event, 'before'),
        end: _flattenPages(pt['end'], event, 'end'),
        after: _flattenPages(pt['after'], event, 'after'),
      ));
    }
    return out;
  }

  /// Treinadores posicionados nos mapas de `trainer_instances.json`.
  static List<Gen1TrainerInstance> parseTrainerInstances(
    Map<String, dynamic> json,
    Map<String, Gen1TrainerClass> classes,
    Set<String> eventIds,
  ) {
    final raw = json['trainers'];
    if (raw is! List) {
      throw const FormatException('trainer_instances.json: trainers ausente');
    }
    final out = <Gen1TrainerInstance>[];
    for (final entry in raw) {
      if (entry is! Map) {
        throw const FormatException('trainer_instances.json: item inválido');
      }
      final map = entry['map'] as String?;
      final sprite = entry['sprite'] as String?;
      final text = entry['text'] as String?;
      final classKey = (entry['class'] as String?)?.toLowerCase();
      if (map == null || map.isEmpty || sprite == null || sprite.isEmpty) {
        throw const FormatException(
          'trainer_instances.json: mapa/sprite ausente',
        );
      }
      if (text == null ||
          text.isEmpty ||
          classKey == null ||
          classKey.isEmpty) {
        throw FormatException(
          'trainer_instances.json[$map]: texto/classe ausente',
        );
      }
      final trainer = classes[classKey];
      if (trainer == null) {
        throw FormatException(
          'trainer_instances.json[$map]: classe "$classKey" desconhecida',
        );
      }
      final party = (entry['party'] as num?)?.toInt() ?? 0;
      if (party < 1 || party > trainer.parties.length) {
        throw FormatException(
          'trainer_instances.json[$map]: party $party fora da faixa',
        );
      }
      final event = entry['event'] as String?;
      if (event != null && !eventIds.contains(event)) {
        throw FormatException(
          'trainer_instances.json[$map]: evento "$event" sem fala',
        );
      }
      out.add(Gen1TrainerInstance(
        map: map,
        mapId: (entry['mapId'] as String?) ?? _snake(map),
        x: (entry['x'] as num?)?.toInt() ?? 0,
        y: (entry['y'] as num?)?.toInt() ?? 0,
        sprite: sprite,
        text: text,
        trainerClass: classKey,
        party: party,
        event: event,
        sight: (entry['sight'] as num?)?.toInt(),
        before: _optionalPages(entry['before']),
        end: _optionalPages(entry['end']),
        after: _optionalPages(entry['after']),
      ));
    }
    return out;
  }

  static List<String> _optionalPages(Object? raw) {
    if (raw is! List) return const [];
    final pages = <String>[];
    for (final page in raw) {
      final lines =
          page is List ? [for (final line in page) line.toString()] : [];
      if (lines.isNotEmpty) pages.add(lines.join('\n'));
    }
    return pages;
  }

  static List<String> _flattenPages(Object? raw, String event, String key) {
    if (raw is! List || raw.isEmpty) {
      throw FormatException('trainer_dialogue.json[$event].$key vazio');
    }
    final pages = <String>[];
    for (final page in raw) {
      final lines =
          page is List ? [for (final line in page) line.toString()] : [];
      if (lines.isEmpty) {
        throw FormatException(
            'trainer_dialogue.json[$event].$key: página vazia');
      }
      pages.add(lines.join('\n'));
    }
    return pages;
  }

  static Map<int, String> _dexToSlug(Map<String, dynamic> speciesJson) {
    final out = <int, String>{};
    final rawSpecies = speciesJson['species'];
    if (rawSpecies is! List) {
      throw const FormatException('species.json: species ausente');
    }
    for (final entry in rawSpecies) {
      if (entry is! Map) continue;
      final dex = (entry['dexNumber'] as num?)?.toInt();
      final slug = entry['slug'] as String?;
      if (dex != null && slug != null) out[dex] = slug;
    }
    return out;
  }

  static String _snake(String value) => value
      .replaceAllMapped(
        RegExp('(?<!^)(?=[A-Z])'),
        (_) => '_',
      )
      .toLowerCase();

  static const _wildSlotWeights = [51, 51, 39, 25, 25, 25, 13, 13, 11, 3];

  static Map<int, String> _numericItemIds(Map<String, dynamic> json) {
    final out = <int, String>{};
    for (final key in const ['items', 'machines']) {
      final raw = json[key];
      if (raw is! List) continue;
      for (final entry in raw) {
        if (entry is! Map) continue;
        final id = (entry['id'] as num?)?.toInt();
        final itemKey = entry['key'] as String?;
        if (id != null && itemKey != null) out[id] = itemKey.toLowerCase();
      }
    }
    return out;
  }

  static void _validate(
    Map<String, Species> species,
    Map<String, Move> moves,
    Map<String, Item> items,
  ) {
    for (final sp in species.values) {
      for (final learn in sp.learnset) {
        if (!moves.containsKey(learn.move)) {
          throw FormatException(
            'species.json[${sp.id}]: golpe "${learn.move}" não existe',
          );
        }
      }
      for (final evo in sp.evolutions) {
        if (!species.containsKey(evo.to)) {
          throw FormatException(
            'species.json[${sp.id}]: evolução para "${evo.to}" não existe',
          );
        }
        final item = evo.item;
        if (item != null && !items.containsKey(item)) {
          throw FormatException(
            'species.json[${sp.id}]: item de evolução "$item" não existe',
          );
        }
      }
    }
  }

  static void _validateTrainers(
    Map<String, Gen1TrainerClass> classes,
    Map<String, Species> species,
    List<Gen1TrainerEvent> events,
  ) {
    for (final trainer in classes.values) {
      if (trainer.number <= 0) {
        throw FormatException('trainers.json[${trainer.id}]: número inválido');
      }
      for (final party in trainer.parties) {
        for (final mon in party) {
          if (!species.containsKey(mon.species)) {
            throw FormatException(
              'trainers.json[${trainer.id}]: espécie "${mon.species}" '
              'não existe',
            );
          }
        }
      }
      if (trainer.moveChoiceMods.toSet().length !=
          trainer.moveChoiceMods.length) {
        throw FormatException(
          'trainers.json[${trainer.id}]: moveChoiceMods duplicados',
        );
      }
      if (trainer.moveChoiceMods.any((mod) => mod < 1 || mod > 4)) {
        throw FormatException(
          'trainers.json[${trainer.id}]: moveChoiceMods fora de 1..4',
        );
      }
      if (trainer.aiRoutine.isEmpty || trainer.aiUses < 1) {
        throw FormatException('trainers.json[${trainer.id}]: IA ausente');
      }
    }

    final seen = <String>{};
    for (final event in events) {
      if (!seen.add(event.event)) {
        throw FormatException(
          'trainer_dialogue.json: evento duplicado "${event.event}"',
        );
      }
      if (event.sight < 0 || event.sight > 15) {
        throw FormatException(
          'trainer_dialogue.json[${event.event}]: sight inválido',
        );
      }
    }
  }

  static List<MoveEffect> _effects(Object? raw) {
    if (raw is! List) return const [];
    final out = <MoveEffect>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final map = Map<String, dynamic>.from(entry);
      final kind = map.remove('kind')?.toString();
      if (kind == null) continue;
      out.add(MoveEffect(kind, map));
    }
    return out;
  }

  static int _intParam(
    List<MoveEffect> effects,
    String kind,
    String key,
    int fallback,
  ) {
    for (final effect in effects) {
      if (effect.kind == kind) return effect.intParam(key, fallback);
    }
    return fallback;
  }

  static Status? _inflicts(List<MoveEffect> effects) {
    for (final effect in effects) {
      if (effect.kind != 'inflictStatus' && effect.kind != 'inflict') {
        continue;
      }
      final name = effect.stringParam('status');
      for (final status in Status.values) {
        if (status.name == name) return status;
      }
    }
    return null;
  }

  static int _inflictChance(List<MoveEffect> effects) {
    for (final effect in effects) {
      if (effect.kind == 'inflictStatus' || effect.kind == 'inflict') {
        return effect.intParam('chance', 100);
      }
    }
    return 0;
  }

  static StatKind? _stat(List<MoveEffect> effects) {
    for (final effect in effects) {
      if (effect.kind != 'statStage') continue;
      final name = effect.stringParam('stat');
      for (final stat in StatKind.values) {
        if (stat.name == name) return stat;
      }
    }
    return null;
  }

  static int _statDelta(List<MoveEffect> effects) {
    for (final effect in effects) {
      if (effect.kind == 'statStage') return effect.intParam('delta');
    }
    return 0;
  }

  static bool _targetSelf(List<MoveEffect> effects) {
    for (final effect in effects) {
      if (effect.kind == 'statStage') {
        return (effect.stringParam('target') ?? 'target') == 'self';
      }
    }
    return false;
  }

  static String _evoMethod(String method) => switch (method) {
        'level' => 'level',
        'item' || 'stone' => 'stone',
        'trade' => 'trade',
        _ => throw FormatException('Método de evolução desconhecido: $method'),
      };

  static ElementType _type(Object? raw) {
    final name = raw?.toString().toLowerCase();
    for (final type in ElementType.values) {
      if (type.name == name) return type;
    }
    throw FormatException('Tipo desconhecido: $raw');
  }

  static Map<String, dynamic> _map(Object? raw) =>
      raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};

  static String _description(Object? pages) {
    if (pages is! List) return '';
    return [
      for (final page in pages)
        if (page is List) page.join(' ') else page.toString(),
    ].join('\n\n');
  }

  static double _round(double value) => double.parse(value.toStringAsFixed(1));
}
