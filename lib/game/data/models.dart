/// Modelos de dados carregados dos arquivos JSON em assets/data.
///
/// Nada aqui contém conteúdo de jogo: nomes, números e tabelas vêm dos JSON.
/// As classes existem apenas para dar tipo e validação ao que foi carregado.
library;

import 'dart:math';
import 'dart:ui' show Color;

/// Os 15 tipos da Geração 1.
enum ElementType {
  normal,
  fire,
  water,
  electric,
  grass,
  ice,
  fighting,
  poison,
  ground,
  flying,
  psychic,
  bug,
  rock,
  ghost,
  dragon,
}

extension ElementTypeX on ElementType {
  String get label => switch (this) {
        ElementType.normal => 'NORMAL',
        ElementType.fire => 'FOGO',
        ElementType.water => 'ÁGUA',
        ElementType.electric => 'ELÉTRICO',
        ElementType.grass => 'PLANTA',
        ElementType.ice => 'GELO',
        ElementType.fighting => 'LUTADOR',
        ElementType.poison => 'VENENO',
        ElementType.ground => 'TERRA',
        ElementType.flying => 'VOADOR',
        ElementType.psychic => 'PSÍQUICO',
        ElementType.bug => 'INSETO',
        ElementType.rock => 'PEDRA',
        ElementType.ghost => 'FANTASMA',
        ElementType.dragon => 'DRAGÃO',
      };

  Color get color => switch (this) {
        ElementType.normal => const Color(0xFF909090),
        ElementType.fire => const Color(0xFFE05020),
        ElementType.water => const Color(0xFF3070E0),
        ElementType.electric => const Color(0xFFE0B020),
        ElementType.grass => const Color(0xFF38A038),
        ElementType.ice => const Color(0xFF60C8D8),
        ElementType.fighting => const Color(0xFFB04030),
        ElementType.poison => const Color(0xFF9040A0),
        ElementType.ground => const Color(0xFFC09040),
        ElementType.flying => const Color(0xFF8090E0),
        ElementType.psychic => const Color(0xFFE05090),
        ElementType.bug => const Color(0xFF90A020),
        ElementType.rock => const Color(0xFFA08840),
        ElementType.ghost => const Color(0xFF604080),
        ElementType.dragon => const Color(0xFF6040E0),
      };
}

/// Condições de status que persistem no tempo (e no save).
enum Status { none, poison, toxic, burn, paralysis, sleep, freeze }

extension StatusX on Status {
  String get label => switch (this) {
        Status.none => '',
        Status.poison => 'envenenado',
        Status.toxic => 'gravemente envenenado',
        Status.burn => 'queimado',
        Status.paralysis => 'paralisado',
        Status.sleep => 'dormindo',
        Status.freeze => 'congelado',
      };

  /// Rótulo curto para a caixa de informações.
  String get short => switch (this) {
        Status.none => '',
        Status.poison => 'PSN',
        Status.toxic => 'TOX',
        Status.burn => 'BRN',
        Status.paralysis => 'PAR',
        Status.sleep => 'SLP',
        Status.freeze => 'FRZ',
      };
}

/// Estágios de atributo (-6..+6), redefinidos ao trocar de criatura.
enum StatKind { attack, defense, speed, special, accuracy, evasion }

extension StatKindX on StatKind {
  String get label => switch (this) {
        StatKind.attack => 'Ataque',
        StatKind.defense => 'Defesa',
        StatKind.speed => 'Velocidade',
        StatKind.special => 'Especial',
        StatKind.accuracy => 'Precisão',
        StatKind.evasion => 'Evasão',
      };
}

/// Curvas de experiência por espécie (as 6 da Gen 1).
///
/// `medium` é a Medium Fast (`n³`) do Red; os nomes antigos foram mantidos
/// para não quebrar saves e dados v1.
enum Growth { fast, medium, slow, mediumSlow, slightlyFast, slightlySlow }

extension GrowthX on Growth {
  String get id => switch (this) {
        Growth.fast => 'fast',
        Growth.medium => 'medium_fast',
        Growth.slow => 'slow',
        Growth.mediumSlow => 'medium_slow',
        Growth.slightlyFast => 'slightly_fast',
        Growth.slightlySlow => 'slightly_slow',
      };

  static Growth fromId(String id) => switch (id) {
        'fast' => Growth.fast,
        'medium' || 'medium_fast' => Growth.medium,
        'slow' => Growth.slow,
        'medium_slow' || 'mediumSlow' => Growth.mediumSlow,
        'slightly_fast' || 'slightlyFast' => Growth.slightlyFast,
        'slightly_slow' || 'slightlySlow' => Growth.slightlySlow,
        _ => throw ArgumentError('Curva de experiência desconhecida: $id'),
      };
}

enum Rarity { common, uncommon, rare, legendary }

extension RarityX on Rarity {
  String get id => name;

  /// Peso padrão de encontro quando o slot não informa `weight`.
  int get baseWeight => switch (this) {
        Rarity.common => 50,
        Rarity.uncommon => 30,
        Rarity.rare => 10,
        Rarity.legendary => 1,
      };

  static Rarity fromId(String id) => switch (id) {
        'common' => Rarity.common,
        'uncommon' => Rarity.uncommon,
        'rare' => Rarity.rare,
        'legendary' => Rarity.legendary,
        _ => throw ArgumentError('Raridade desconhecida: $id'),
      };
}

/// Fonte de obtenção de uma espécie exibida no GPDex ("ONDE ENCONTRAR").
class HabitatSource {
  final String kind;
  final String? method;
  final String? mapId;
  final int? level;
  final String? version;
  final String? from;
  final String? item;
  final String? giveSpecies;
  final String? tradeId;
  final bool postgame;
  final String? note;
  final String? eventFlag;

  const HabitatSource({
    required this.kind,
    this.method,
    this.mapId,
    this.level,
    this.version,
    this.from,
    this.item,
    this.giveSpecies,
    this.tradeId,
    this.postgame = false,
    this.note,
    this.eventFlag,
  });
}

/// Raridade e fontes de obtenção de uma espécie (`rarity.json`).
class SpeciesRarity {
  final Rarity rarity;
  final double? maxChance;
  final List<String> reasons;
  final List<HabitatSource> sources;

  const SpeciesRarity({
    required this.rarity,
    this.maxChance,
    this.reasons = const [],
    this.sources = const [],
  });
}

/// Como uma espécie evolui.
enum EvoMethod { level, stone, trade }

extension EvoMethodX on EvoMethod {
  String get id => name;
  static EvoMethod fromId(String id) => switch (id) {
        'level' => EvoMethod.level,
        'stone' => EvoMethod.stone,
        'trade' => EvoMethod.trade,
        _ => throw ArgumentError('Método de evolução desconhecido: $id'),
      };
}

/// Categoria de um golpe (a Geração 1 decide pelo tipo; guardamos explícito).
enum MoveCategory { physical, special, status }

extension MoveCategoryX on MoveCategory {
  static MoveCategory fromId(String id) => switch (id) {
        'physical' => MoveCategory.physical,
        'special' => MoveCategory.special,
        'status' => MoveCategory.status,
        _ => throw ArgumentError('Categoria de golpe desconhecida: $id'),
      };
}

/// Efeito declarativo de um golpe. O motor interpreta por [kind].
class MoveEffect {
  final String kind;
  final Map<String, dynamic> params;
  const MoveEffect(this.kind, [this.params = const {}]);

  int intParam(String key, [int fallback = 0]) {
    final v = params[key];
    return v is num ? v.toInt() : fallback;
  }

  String? stringParam(String key) {
    final v = params[key];
    return v is String ? v : null;
  }

  bool boolParam(String key, [bool fallback = false]) {
    final v = params[key];
    return v is bool ? v : fallback;
  }
}

class Move {
  final String id;
  final String name;
  final ElementType type;
  final MoveCategory category;
  final int power;
  final int accuracy;
  final int pp;
  final int priority;
  final List<MoveEffect> effects;
  final String anim;

  /// Efeito do pokered (`moves.json → effectId`), quando conhecido.
  final String? effectId;

  // Campos derivados para compatibilidade com o motor atual (P2 usa effects).
  final Status? inflicts;
  final int inflictChance;
  final StatKind? stat;
  final int statDelta;
  final bool targetSelf;
  final int minHits;
  final int maxHits;
  final bool highCrit;
  final int recoil;
  final int drain;

  const Move({
    required this.id,
    required this.name,
    required this.type,
    required this.category,
    required this.power,
    required this.accuracy,
    required this.pp,
    this.priority = 0,
    this.effects = const [],
    this.anim = 'contact',
    this.effectId,
    this.inflicts,
    this.inflictChance = 0,
    this.stat,
    this.statDelta = 0,
    this.targetSelf = false,
    this.minHits = 1,
    this.maxHits = 1,
    this.highCrit = false,
    this.recoil = 0,
    this.drain = 0,
  });

  bool get damaging => power > 0;
  bool get multiHit => maxHits > 1;
  bool get isStatus => category == MoveCategory.status;
}

class Learn {
  final int level;
  final String move;
  const Learn(this.level, this.move);
}

class Evolution {
  final EvoMethod method;
  final String to;
  final int level;
  final String? item;
  const Evolution({
    required this.method,
    required this.to,
    this.level = 0,
    this.item,
  });
}

class Species {
  final String id;
  final String name;
  final List<ElementType> types;
  final int hp, atk, def, spd, special;
  final int xpYield;
  final int captureRate;
  final Growth growth;
  final Rarity rarity;
  final List<Learn> learnset;
  final List<Evolution> evolutions;

  /// Golpes que a espécie pode aprender por TM/HM (Gen 1).
  ///
  /// `null` no conteúdo v1 (sem restrição); no Red, lista vazia significa
  /// que a espécie não aprende nenhuma máquina.
  final List<String>? tmhm;

  /// Número da Pokédex nacional (1..151) na fonte do Red; `0` no conteúdo v1.
  final int dex;

  // Dados de GPDex / apresentação.
  final double height;
  final double weight;
  final String category;
  final String description;

  /// Paleta de 4 tons do modo COR (0 claro → 3 escuro), derivada do Red.
  ///
  /// `null` no conteúdo v1; no Gen 1 todas as 151 espécies têm paleta SGB ou
  /// override documentado em `assets/data/gen1/species_colors.json`.
  final List<Color>? palette;

  /// Paleta shiny derivada da paleta normal (`species_colors.json`).
  final List<Color>? shinyPalette;

  const Species({
    required this.id,
    required this.name,
    required this.types,
    required this.hp,
    required this.atk,
    required this.def,
    required this.spd,
    required this.special,
    required this.xpYield,
    required this.captureRate,
    required this.growth,
    this.rarity = Rarity.common,
    required this.learnset,
    this.evolutions = const [],
    this.tmhm,
    this.dex = 0,
    this.height = 0,
    this.weight = 0,
    this.category = '',
    this.description = '',
    this.palette,
    this.shinyPalette,
  });

  ElementType get type => types.first;
  bool get dualType => types.length > 1;
  bool get isRare => rarity == Rarity.rare || rarity == Rarity.legendary;

  /// Prefixo de 3 dígitos da Pokédex usado nos assets nativos do Red.
  String get dexName => dex.toString().padLeft(3, '0');

  String get frontAsset => 'assets/images/pokemon/front/$dexName.png';
  String get backAsset => 'assets/images/pokemon/back/$dexName.png';
  String get iconAsset => 'assets/images/pokemon/icons/$dexName.png';

  /// Primeira evolução por nível (compatibilidade com o motor atual).
  Evolution? get levelEvolution {
    for (final e in evolutions) {
      if (e.method == EvoMethod.level) return e;
    }
    return null;
  }

  String? get evolvesTo => levelEvolution?.to;
  int get evolveLevel => levelEvolution?.level ?? 0;
  EvoMethod get evoMethod => levelEvolution?.method ?? EvoMethod.level;
  String? get evolveItem {
    for (final e in evolutions) {
      if (e.method == EvoMethod.stone) return e.item;
    }
    return null;
  }

  /// Evolução por pedra que reage a [itemId] (ou `null`).
  Evolution? stoneEvolutionFor(String itemId) {
    for (final e in evolutions) {
      if (e.method == EvoMethod.stone && e.item == itemId) return e;
    }
    return null;
  }

  /// Evolução por troca (Kadabra→Alakazam etc.), usada pelo Cabo Link (D15).
  Evolution? get tradeEvolution {
    for (final e in evolutions) {
      if (e.method == EvoMethod.trade) return e;
    }
    return null;
  }
}

class Item {
  final String id;
  final String name;
  final String desc;
  final String category;
  final String pocket;
  final int price;
  final Map<String, dynamic> effect;
  const Item({
    required this.id,
    required this.name,
    required this.desc,
    this.category = 'misc',
    this.pocket = 'items',
    this.price = 0,
    this.effect = const {},
  });

  bool get isKey => pocket == 'key';
  bool get isBall => category == 'ball';
  bool get isStone => category == 'stone';
  bool get isMedicine => category == 'medicine';
  bool get isTm => category == 'tm';
  bool get isPpUp => effect['kind'] == 'ppUp';
  bool get isRepel => effect['kind'] == 'repel';
  bool get isBicycle => effect['kind'] == 'bicycle';
  bool get isRod => effect['kind'] == 'rod';
  bool get isEscapeRope => effect['kind'] == 'escapeRope';
  bool get isRareCandy => effect['kind'] == 'rareCandy';

  /// Item fictício do single-player que substitui a troca (D15).
  bool get isLinkCable => effect['kind'] == 'linkTrade';

  /// Passos de proteção do Repelente (0 quando não é um repelente).
  int get repelSteps => isRepel ? effectInt('steps') : 0;

  /// Tipo de esfera (`poke`, `great`, `ultra`, `master`, `safari`).
  ///
  /// Usa o campo `effect.ball` quando existe (dados Gen 1) e cai para os ids
  /// legados v1 (`ball_great`) para não quebrar enquanto o runtime não migra.
  String get ballKind {
    final raw = effect['ball'];
    if (raw is String && raw.isNotEmpty) return raw;
    return switch (id) {
      'ball_great' || 'great_ball' => 'great',
      'ball_ultra' || 'ultra_ball' => 'ultra',
      'ball_master' || 'master_ball' => 'master',
      'safari_ball' => 'safari',
      _ => 'poke',
    };
  }

  /// Id do item no formato de arquivo de ícone (Gen 1 → arte legada).
  ///
  /// Os ids do Red (`poke_ball`, `super_potion`, `tm01`…) não batem com os
  /// nomes da v1; este mapa reaproveita a arte existente até a Fase 3.
  static const _iconAliases = {
    'poke_ball': 'ball',
    'great_ball': 'ball_great',
    'ultra_ball': 'ball_ultra',
    'master_ball': 'ball_master',
    'safari_ball': 'ball',
    'super_potion': 'superpotion',
    'hyper_potion': 'hyperpotion',
    'max_potion': 'maxpotion',
    'full_restore': 'fullrestore',
    'max_revive': 'maxrevive',
  };

  String get _iconName {
    final alias = _iconAliases[id];
    if (alias != null) return alias;
    if (RegExp(r'^tm(0[1-9]|1[0-9]|20)$').hasMatch(id)) return 'item_$id';
    if (RegExp(r'^hm0[1-4]$').hasMatch(id)) return 'item_$id';
    return id;
  }

  /// Caminho relativo a `assets/images/` usado pelo loader de imagens.
  String get iconFile => 'items/$_iconName.png';

  /// Ícone 16x16 gerado por `tools/generate_assets.py`.
  String get iconAsset => 'assets/images/$iconFile';

  int effectInt(String key, [int fallback = 0]) {
    final v = effect[key];
    return v is num ? v.toInt() : fallback;
  }
}

/// Matriz completa de tipos. Valores ausentes valem 1.0.
class TypeChart {
  final Map<ElementType, Map<ElementType, double>> _chart;
  const TypeChart(this._chart);

  double multiplier(ElementType attack, ElementType defense) =>
      _chart[attack]?[defense] ?? 1.0;
}

class TrainerMon {
  final String species;
  final int level;
  const TrainerMon(this.species, this.level);
}

class TrainerDef {
  final String id;
  final String name;
  final String trainerClass;

  /// Mapa onde a instância aparece (usado pelas recompensas de ginásio).
  final String mapId;
  final String sprite;

  /// Retrato nativo de batalha (56×56); vazio quando não há arte da classe.
  final String portrait;

  /// Paleta de 4 tons do retrato no modo COR (`trainer_colors.json`).
  final List<Color>? palette;
  final int sight;
  final int moneyBonus;
  final int? badge;
  final List<String> lines;
  final List<String> afterLines;
  final List<TrainerMon> team;
  const TrainerDef({
    required this.id,
    required this.name,
    this.trainerClass = '',
    this.mapId = '',
    this.sprite = '',
    this.portrait = '',
    this.palette,
    this.sight = 0,
    this.moneyBonus = 20,
    this.badge,
    this.lines = const [],
    this.afterLines = const [],
    this.team = const [],
  });

  int get strongestLevel =>
      team.fold(0, (best, mon) => mon.level > best ? mon.level : best);
}

class PrizeDef {
  final String kind;
  final String? species;
  final String? item;
  final int level;
  final int price;
  const PrizeDef({
    required this.kind,
    this.species,
    this.item,
    this.level = 0,
    required this.price,
  });
}

class PrizeVendorDef {
  final String id;
  final String kind;
  final String textId;
  final List<PrizeDef> prizes;
  const PrizeVendorDef({
    required this.id,
    required this.kind,
    required this.textId,
    required this.prizes,
  });
}

class TradeDef {
  final String id;
  final String giveSpecies;
  final String receiveSpecies;
  final String nickname;
  final String dialogSet;

  /// `textId` do NPC que oferece a troca; `null` em entradas não usadas.
  final String? textId;
  const TradeDef({
    required this.id,
    required this.giveSpecies,
    required this.receiveSpecies,
    required this.nickname,
    required this.dialogSet,
    this.textId,
  });
}

class EncounterSlot {
  final String species;
  final int minLevel;
  final int maxLevel;
  final int weight;
  const EncounterSlot({
    required this.species,
    required this.minLevel,
    required this.maxLevel,
    required this.weight,
  });
}

class EncounterTable {
  final String id;
  final int rate;
  final List<EncounterSlot> slots;
  final String? requiresFlag;

  /// Número mínimo de insígnias para a tabela ser sorteada.
  final int requiresBadges;
  const EncounterTable({
    required this.id,
    required this.rate,
    required this.slots,
    this.requiresFlag,
    this.requiresBadges = 0,
  });

  bool unlockedBy(Set<String> flags, {int badges = 0}) =>
      (requiresFlag == null || flags.contains(requiresFlag)) &&
      badges >= requiresBadges;

  int get totalWeight => slots.fold(0, (sum, s) => sum + s.weight);

  EncounterSlot? pick(Random rng) {
    if (slots.isEmpty) return null;
    final total = slots.fold(0, (sum, s) => sum + s.weight);
    if (total <= 0) return slots.first;
    var roll = rng.nextInt(total);
    for (final slot in slots) {
      if (roll < slot.weight) return slot;
      roll -= slot.weight;
    }
    return slots.last;
  }
}

/// Espécie e nível de uma entrada de pesca (`fishing.json`).
class FishingSlot {
  final String species;
  final int level;
  const FishingSlot({required this.species, required this.level});
}

/// Tabela de uma vara de pesca do Red.
///
/// `old_rod` e `good_rod` usam [slots]; `super_rod` usa [groups] + [mapGroups]
/// (grupo por id de mapa). A resolução fiel fica em `world/fishing.dart`.
class FishingRodDef {
  final String id;
  final int biteRate;
  final List<FishingSlot> slots;
  final Map<int, List<FishingSlot>> groups;
  final Map<String, int> mapGroups;

  const FishingRodDef({
    required this.id,
    required this.biteRate,
    this.slots = const [],
    this.groups = const {},
    this.mapGroups = const {},
  });
}

class ShopEntry {
  final String item;
  final int price;

  /// Insígnias mínimas para o item aparecer na loja (sortimento progressivo).
  final int minBadges;

  /// Flag opcional que também libera o item (ex.: evento da história).
  final String? flag;

  const ShopEntry(this.item, this.price, {this.minBadges = 0, this.flag});
}

class ShopDef {
  final String id;
  final String name;
  final List<ShopEntry> entries;
  const ShopDef({required this.id, required this.name, required this.entries});
}

class TmDef {
  final String id;
  final String move;
  final String item;

  /// HM: ensina o golpe sem ser consumida (reutilizável).
  final bool hm;
  const TmDef({
    required this.id,
    required this.move,
    required this.item,
    this.hm = false,
  });
}

/// Tudo que é carregado de assets/data de uma vez.
class GameData {
  final TypeChart typeChart;
  final Map<String, Move> moves;
  final Map<String, Species> species;
  final Map<String, Item> items;
  final Map<String, TrainerDef> trainers;
  final Map<String, EncounterTable> encounters;
  final Map<String, EncounterTable> encountersBlue;
  final Map<String, FishingRodDef> fishing;
  final Map<String, ShopDef> shops;
  final Map<String, TmDef> tms;
  final Map<String, TradeDef> trades;
  final Map<String, PrizeVendorDef> prizes;
  final Map<String, PrizeVendorDef> prizesBlue;
  final Map<String, SpeciesRarity> rarityInfo;
  final Map<String, String> strings;
  final Map<String, String> stringsEn;
  final List<String> starters;
  final Move struggle;
  final int saveVersion;

  const GameData({
    required this.typeChart,
    required this.moves,
    required this.species,
    required this.items,
    required this.trainers,
    required this.encounters,
    this.encountersBlue = const {},
    this.fishing = const {},
    required this.shops,
    required this.tms,
    this.trades = const {},
    this.prizes = const {},
    this.prizesBlue = const {},
    required this.strings,
    this.stringsEn = const {},
    this.rarityInfo = const {},
    required this.starters,
    required this.struggle,
    this.saveVersion = 2,
  });

  /// Tabelas selvagens da versão escolhida no Novo Jogo (`red`/`blue`).
  Map<String, EncounterTable> encountersFor(String gameVersion) =>
      gameVersion == 'blue' ? encountersBlue : encounters;

  /// Prêmios do Cassino da versão escolhida (`red`/`blue`).
  Map<String, PrizeVendorDef> prizesFor(String gameVersion) =>
      gameVersion == 'blue' ? prizesBlue : prizes;
}

class DataException implements Exception {
  final String message;
  DataException(this.message);
  @override
  String toString() => 'DataException: $message';
}
