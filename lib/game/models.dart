/// Modelos de dados persistentes: criaturas, inventário e estado do jogo.
library;

import 'dart:convert';
import 'dart:ui' show Color;
import 'dart:math';
import 'data.dart';
import 'oak_quest.dart';
import 'options.dart';
import 'save_storage.dart';

// Funções auxiliares para ler JSON com segurança.
int _asInt(Object? v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? fallback;
  return fallback;
}

String _asString(Object? v, [String fallback = '']) =>
    v is String ? v : fallback;

Map<String, dynamic> _asMap(Object? v) {
  if (v is Map) return Map<String, dynamic>.from(v);
  return <String, dynamic>{};
}

List<String> _asStringList(Object? v) {
  if (v is List) return [for (final e in v) e.toString()];
  return const [];
}

// Um golpe aprendido com PP atual e melhorias.
class MoveSlot {
  final String id;
  int pp;

  /// Quantos PP Up já foram aplicados neste golpe (0–3).
  int ppUps;
  MoveSlot(this.id, this.pp, {this.ppUps = 0});

  /// Teto de PP da Gen 3: base + `floor(base * ppUps / 5)`.
  int get maxPp => move.pp + (move.pp * ppUps) ~/ 5;

  static const maxPpUps = 3;

  bool get canPpUp => ppUps < maxPpUps;

  /// Aplica um PP Up, aumentando o máximo e o PP atual na mesma medida.
  bool applyPpUp() {
    if (!canPpUp) return false;
    final before = maxPp;
    ppUps++;
    pp = min(maxPp, pp + (maxPp - before));
    return true;
  }

  Move get move => Data.moves[id]!;
  Map<String, dynamic> toJson() => {'id': id, 'pp': pp, 'ppUps': ppUps};
  factory MoveSlot.fromJson(Map<String, dynamic> j) => MoveSlot(
        _asString(j['id']),
        _asInt(j['pp'], 1),
        ppUps: _asInt(j['ppUps']).clamp(0, maxPpUps),
      );
}

// Dados de um Pokémon: espécie, nível, golpes e atributos.
class Creature {
  String speciesId;
  int level;
  int xp;
  int hp;
  List<MoveSlot> moves;

  /// Status persistente (veneno, queimadura, paralisia, sono, congelamento).
  Status status;
  int sleepTurns;

  /// Apelido opcional (P4). Vazio significa usar o nome da espécie.
  String nickname;

  /// Origem do Pokémon. Vazio/0 em saves antigos equivale ao jogador atual.
  String otName;
  int otId;

  /// Determinant Values (0..15) — variam por indivíduo.
  ///
  /// O DV de HP é derivado dos bits menos significativos dos outros DVs na
  /// Geração 1; [dvHp] é mantido apenas para compatibilidade de save.
  int dvHp, dvAtk, dvDef, dvSpd, dvSpecial;

  /// Stat experience (0..65535 na Gen 1), concedida pelas estatísticas-base
  /// da criatura derrotada.
  int evHp, evAtk, evDef, evSpd, evSpecial;

  Creature({
    required this.speciesId,
    required this.level,
    required this.xp,
    required this.hp,
    required this.moves,
    this.status = Status.none,
    this.sleepTurns = 0,
    this.nickname = '',
    this.otName = '',
    this.otId = 0,
    this.dvHp = 8,
    this.dvAtk = 8,
    this.dvDef = 8,
    this.dvSpd = 8,
    this.dvSpecial = 8,
    this.evHp = 0,
    this.evAtk = 0,
    this.evDef = 0,
    this.evSpd = 0,
    this.evSpecial = 0,
  });

  factory Creature.create(
    String speciesId,
    int level, {
    Random? rng,
  }) {
    final sp = Data.species[speciesId];
    if (sp == null) {
      throw StateError('Espécie desconhecida: $speciesId');
    }
    final ids = <String>[];
    for (final l in sp.learnset) {
      if (l.level <= level && !ids.contains(l.move)) ids.add(l.move);
    }
    final last = ids.length > 4 ? ids.sublist(ids.length - 4) : ids;
    final r = rng ?? Random();
    int dv() => r.nextInt(16);
    final dvAtk = dv();
    final dvDef = dv();
    final dvSpd = dv();
    final dvSpecial = dv();
    final c = Creature(
      speciesId: speciesId,
      level: level,
      xp: Data.xpForLevel(level, sp.growth),
      hp: 1,
      moves: [
        for (final id in last) MoveSlot(id, Data.moves[id]?.pp ?? 1),
      ],
      dvHp: hpDvFrom(dvAtk, dvDef, dvSpd, dvSpecial),
      dvAtk: dvAtk,
      dvDef: dvDef,
      dvSpd: dvSpd,
      dvSpecial: dvSpecial,
    );
    c.hp = c.maxHp;
    return c;
  }

  Species get species => Data.species[speciesId]!;

  /// Paleta visual da criatura no modo de cor escolhido.
  List<Color>? get spritePalette {
    return species.palette;
  }

  String get name => nickname.isEmpty ? species.name : nickname;

  bool isOriginalTrainer(String playerName, int trainerId) {
    if (otName.isEmpty && otId == 0) return true;
    return otName == playerName && otId == trainerId;
  }

  ElementType get type => species.type;
  List<ElementType> get types => species.types;
  Growth get growth => species.growth;
  int get captureRate => species.captureRate;

  static int _clampEv(int v) => v.clamp(0, 65535);
  static int _clampDv(int v) => v.clamp(0, 15);

  /// DV de HP da Gen 1: bits 3..0 de Ataque, Defesa, Velocidade e Especial.
  static int hpDvFrom(int atk, int def, int spd, int special) =>
      ((atk & 1) << 3) | ((def & 1) << 2) | ((spd & 1) << 1) | (special & 1);

  int get _hpDv => hpDvFrom(dvAtk, dvDef, dvSpd, dvSpecial);

  /// Bônus de stat experience da Gen 1: `floor(ceil(sqrt(EV)) / 4)`.
  ///
  /// O arredondamento para cima da raiz é parte da fórmula original; usar
  /// `floor(sqrt(EV) / 4)` subestima o bônus em EVs não quadrados perfeitos.
  static int statExpBonus(int ev) => (sqrt(_clampEv(ev)).ceil() / 4).floor();

  static int _evBonusFor(int ev) => statExpBonus(ev);

  int _stat(int base, int dv, int ev) {
    final v =
        (((base + _clampDv(dv)) * 2 + _evBonusFor(ev)) * level) ~/ 100 + 5;
    return min(999, v);
  }

  int get maxHp {
    final v = (((species.hp + _hpDv) * 2 + _evBonusFor(evHp)) * level) ~/ 100 +
        level +
        10;
    return min(999, v);
  }

  int get attack => _stat(species.atk, dvAtk, evAtk);
  int get defense => _stat(species.def, dvDef, evDef);
  int get speed => _stat(species.spd, dvSpd, evSpd);
  int get special => _stat(species.special, dvSpecial, evSpecial);

  bool get fainted => hp <= 0;

  /// Progresso (0..100) dentro do nível atual.
  int get xpPercent {
    final lo = Data.xpForLevel(level, growth);
    final hi = Data.xpForLevel(level + 1, growth);
    final span = hi - lo;
    if (span <= 0) return 0;
    return (((xp - lo) * 100) ~/ span).clamp(0, 100);
  }

  void heal() {
    hp = maxHp;
    status = Status.none;
    sleepTurns = 0;
    for (final m in moves) {
      m.pp = m.maxPp;
    }
  }

  Map<String, dynamic> toJson() => {
        'species': speciesId,
        'level': level,
        'xp': xp,
        'hp': hp,
        'moves': [for (final m in moves) m.toJson()],
        'status': status.name,
        'sleep': sleepTurns,
        'nickname': nickname,
        'otName': otName,
        'otId': otId,
        'dvh': _hpDv,
        'dva': dvAtk,
        'dvd': dvDef,
        'dvs': dvSpd,
        'dvspe': dvSpecial,
        'evh': evHp,
        'eva': evAtk,
        'evd': evDef,
        'evs': evSpd,
        'evspe': evSpecial,
      };

  factory Creature.fromJson(Map<String, dynamic> j) => Creature(
        speciesId: _asString(j['species']),
        level: _asInt(j['level'], 1),
        xp: _asInt(j['xp']),
        hp: _asInt(j['hp'], 1),
        moves: [
          for (final m in (j['moves'] as List? ?? const []))
            MoveSlot.fromJson(_asMap(m))
        ],
        status: Status.values.firstWhere(
          (s) => s.name == _asString(j['status'], 'none'),
          orElse: () => Status.none,
        ),
        sleepTurns: _asInt(j['sleep']),
        nickname: _asString(j['nickname']),
        otName: _asString(j['otName']),
        otId: _asInt(j['otId']),
        dvHp: _asInt(
                j['dvh'],
                hpDvFrom(_asInt(j['dva'], 8), _asInt(j['dvd'], 8),
                    _asInt(j['dvs'], 8), _asInt(j['dvspe'], 8)))
            .clamp(0, 15),
        dvAtk: _asInt(j['dva'], 8).clamp(0, 15),
        dvDef: _asInt(j['dvd'], 8).clamp(0, 15),
        dvSpd: _asInt(j['dvs'], 8).clamp(0, 15),
        dvSpecial: _asInt(j['dvspe'], 8).clamp(0, 15),
        evHp: _asInt(j['evh']).clamp(0, 65535),
        evAtk: _asInt(j['eva']).clamp(0, 65535),
        evDef: _asInt(j['evd']).clamp(0, 65535),
        evSpd: _asInt(j['evs']).clamp(0, 65535),
        evSpecial: _asInt(j['evspe']).clamp(0, 65535),
      );
}

class SaveSlotInfo {
  final int slot;
  final String playerName;
  final int badges;
  final int playTimeSeconds;
  final int seen;
  final int owned;
  final int teamSize;
  final int money;
  final int savedAt;
  const SaveSlotInfo({
    required this.slot,
    required this.playerName,
    required this.badges,
    required this.playTimeSeconds,
    required this.seen,
    required this.owned,
    required this.teamSize,
    required this.money,
    required this.savedAt,
  });

  String get playTimeLabel {
    final h = playTimeSeconds ~/ 3600;
    final m = (playTimeSeconds % 3600) ~/ 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  bool hasBadge(int index) => (badges & (1 << index)) != 0;

  /// Quantidade de insígnias conquistadas (o campo [badges] é bitmask).
  int get badgeCount {
    var n = 0;
    for (var i = 0; i < badgeNames.length; i++) {
      if (hasBadge(i)) n++;
    }
    return n;
  }
}

/// Nomes e ícones das oito insígnias (bitmask em [GameState.badges]).
const List<String> badgeNames = [
  'Rocha',
  'Onda',
  'Brasa',
  'Folha',
  'Faísca',
  'Vento',
  'Gelo',
  'Liga',
];

String badgeIconAsset(int index) => 'assets/images/badges/badge_$index.png';

/// `ViridianCityCheckGymOpenScript`: as sete primeiras insígnias liberam o
/// Ginásio de Viridian (a Insígnia Terra é a recompensa de Giovanni).
bool viridianGymOpen(int badges) => (badges & 0x7f) == 0x7f;

/// `PewterCityCheckPlayerLeavingEastScript`: a saída leste de Pewter só abre
/// depois de vencer Brock (flag `beat:trainer_pewter_gym_4_1` ou Insígnia
/// Rocha, que é a mesma recompensa).
bool pewterEastOpen(int badges, Set<String> flags) =>
    (badges & 1) != 0 || flags.contains('beat:trainer_pewter_gym_4_1');

/// Sprite do herói no mundo conforme o gênero escolhido na intro.
String playerSpriteFor(String gender) => gender == 'girl' ? 'girl' : 'red';

// Todo o progresso do jogador que vai para o save.
class GameState {
  static const currentSaveVersion = 11;

  /// Menor save ainda aceito (v6-v10 são migrados; v11 consolida o Red único).
  static const minReadableSaveVersion = 6;
  static const boxCount = 12;
  static const boxSize = 20;

  /// Teto de dinheiro exibível no HUD (¥999.999).
  static const maxMoney = 999999;

  /// Teto de moedas do Cassino (a COIN CASE guarda até 9999).
  static const maxCoins = 9999;

  int saveVersion;
  String mapId;
  int x;
  int y;
  int dir; // índice de Dir

  String playerName;
  String rivalName;
  String gender; // 'boy' | 'girl' (intro do professor)

  int trainerId;
  int money;
  int coins; // moedas do Cassino (COIN CASE)
  int badges; // bitmask de 8 insígnias
  Set<String> dexSeen;
  Set<String> dexOwned;
  int playTimeSeconds;

  List<Creature> team;
  List<List<Creature>> boxes;
  int currentBox;

  Map<String, int> items;
  Set<String> flags;
  Map<String, dynamic> options;

  /// Passos restantes de Repelente (0 = inativo).
  int repelSteps;

  /// Estado do Jogo do Safari (0 fora da caçada).
  int safariBalls;
  int safariSteps;

  /// Criatura deixada na Creche Pokémon e o nível-base da última visita.
  Creature? daycareMon;
  int daycareStartLevel;

  String lastCenterMap;
  int lastCenterX;
  int lastCenterY;

  List<Map<String, dynamic>> hallOfFame;

  GameState({
    this.saveVersion = currentSaveVersion,
    required this.mapId,
    required this.x,
    required this.y,
    required this.dir,
    required this.team,
    required this.boxes,
    required this.currentBox,
    required this.items,
    required this.flags,
    required this.playerName,
    required this.rivalName,
    this.gender = 'boy',
    required this.trainerId,
    required this.money,
    this.coins = 0,
    required this.badges,
    required this.dexSeen,
    required this.dexOwned,
    required this.playTimeSeconds,
    required this.options,
    this.repelSteps = 0,
    this.safariBalls = 0,
    this.safariSteps = 0,
    this.daycareMon,
    this.daycareStartLevel = 0,
    required this.lastCenterMap,
    required this.lastCenterX,
    required this.lastCenterY,
    required this.hallOfFame,
  });

  /// Estado inicial do Pokémon Red: quarto do protagonista em Pallet Town.
  factory GameState.newGame() {
    final boxes = [
      for (var i = 0; i < boxCount; i++) <Creature>[],
    ];
    return GameState(
      mapId: 'reds_house_2f',
      x: 3,
      y: 2,
      dir: 0,
      team: [],
      boxes: boxes,
      currentBox: 0,
      items: {
        'potion': 3,
        'super_potion': 1,
        'poke_ball': 5,
        'link_cable': 1,
      },
      flags: {},
      playerName: 'JOGADOR',
      rivalName: 'DAVI',
      gender: 'boy',
      trainerId: Random().nextInt(99999),
      money: 3000,
      badges: 0,
      dexSeen: {},
      dexOwned: {},
      playTimeSeconds: 0,
      options: defaultGameOptions(),
      lastCenterMap: 'reds_house_2f',
      lastCenterX: 3,
      lastCenterY: 2,
      hallOfFame: [],
    );
  }

  // Compatibilidade com o save v1 e com a UI atual.
  String get healMap => lastCenterMap;
  set healMap(String value) => lastCenterMap = value;
  int get healX => lastCenterX;
  set healX(int value) => lastCenterX = value;
  int get healY => lastCenterY;
  set healY(int value) => lastCenterY = value;

  List<Creature> get box => boxes[currentBox];
  set box(List<Creature> value) => boxes[currentBox] = value;

  Map<String, dynamic> toJson() => {
        'saveVersion': currentSaveVersion,
        'mapId': mapId,
        'x': x,
        'y': y,
        'dir': dir,
        'playerName': playerName,
        'rivalName': rivalName,
        'gender': gender,
        'trainerId': trainerId,
        'money': money,
        'coins': coins,
        'badges': badges,
        'dexSeen': dexSeen.toList(),
        'dexOwned': dexOwned.toList(),
        'playTimeSeconds': playTimeSeconds,
        'team': [for (final c in team) c.toJson()],
        'boxes': [
          for (final box in boxes) [for (final c in box) c.toJson()]
        ],
        'currentBox': currentBox,
        'items': items,
        'flags': flags.toList(),
        'options': normalizeOptions(options),
        'repelSteps': repelSteps,
        'safariBalls': safariBalls,
        'safariSteps': safariSteps,
        'daycare': daycareMon == null
            ? null
            : {
                'mon': daycareMon!.toJson(),
                'startLevel': daycareStartLevel,
              },
        'lastCenter': {
          'map': lastCenterMap,
          'x': lastCenterX,
          'y': lastCenterY,
        },
        'hallOfFame': hallOfFame,
        // Campos legados, mantidos para leitura por versões antigas.
        'box': [for (final c in box) c.toJson()],
        'healMap': lastCenterMap,
        'healX': lastCenterX,
        'healY': lastCenterY,
      };

  factory GameState.fromJson(Map<String, dynamic> j) {
    final version = _asInt(j['saveVersion'], 1);
    final legacyBox = [
      for (final c in (j['box'] as List? ?? const []))
        Creature.fromJson(_asMap(c))
    ];

    List<List<Creature>> boxes;
    final rawBoxes = j['boxes'];
    if (rawBoxes is List) {
      boxes = [
        for (final box in rawBoxes)
          if (box is List)
            [for (final c in box) Creature.fromJson(_asMap(c))]
          else
            <Creature>[]
      ];
    } else {
      boxes = [
        for (var i = 0; i < boxCount; i++) <Creature>[],
      ];
      if (legacyBox.isNotEmpty) boxes[0] = legacyBox;
    }
    while (boxes.length < boxCount) {
      boxes.add(<Creature>[]);
    }

    final team = [
      for (final c in (j['team'] as List? ?? const []))
        Creature.fromJson(_asMap(c))
    ];

    final lastCenter = _asMap(j['lastCenter']);
    final lastMap =
        _asString(lastCenter['map'], _asString(j['healMap'], 'reds_house_2f'));
    final lastX = _asInt(lastCenter['x'], _asInt(j['healX'], 4));
    final lastY = _asInt(lastCenter['y'], _asInt(j['healY'], 2));

    final seen = <String>{};
    final owned = <String>{};
    if (j['dexSeen'] is List) seen.addAll(_asStringList(j['dexSeen']));
    final hasOwnedField = j['dexOwned'] is List;
    if (hasOwnedField) owned.addAll(_asStringList(j['dexOwned']));
    // Save v1 (ou v2 sem o campo) deriva o que foi capturado das criaturas
    // que o jogador já possui, sem inventar espécies que ele nunca viu.
    if (version < 2 || !hasOwnedField) {
      for (final c in [...team, ...boxes.expand((b) => b)]) {
        seen.add(c.speciesId);
        owned.add(c.speciesId);
      }
    }

    final mergedOptions = normalizeOptions(_asMap(j['options']));
    final daycareRaw = _asMap(j['daycare']);
    final daycareMonRaw = daycareRaw['mon'];
    final daycareMon =
        daycareMonRaw is Map ? Creature.fromJson(_asMap(daycareMonRaw)) : null;
    final daycareStart = daycareMon == null
        ? 0
        : _asInt(daycareRaw['startLevel'], 1).clamp(1, 100);

    final mapId = _asString(j['mapId'], 'reds_house_2f');
    final flags = _asStringList(j['flags']).toSet();
    final savedBadges = _asInt(j['badges']);
    final savedItems = {
      for (final e in _asMap(j['items']).entries) e.key: _asInt(e.value)
    };
    OakQuest.migrateSaveFlags(
      flags,
      mapId: mapId,
      teamCount: team.length,
      storedCount: boxes.fold(0, (n, b) => n + b.length),
      badges: savedBadges,
      hasPokedex: (savedItems['pokedex'] ?? 0) > 0 ||
          flags.contains('event_got_pokedex'),
    );
    return GameState(
      saveVersion: currentSaveVersion,
      mapId: mapId,
      x: _asInt(j['x'], 3),
      y: _asInt(j['y'], 2),
      dir: _asInt(j['dir']),
      playerName: _asString(j['playerName'], 'JOGADOR'),
      rivalName: _asString(j['rivalName'], 'DAVI'),
      gender: _asString(j['gender'], 'boy') == 'girl' ? 'girl' : 'boy',
      trainerId: _asInt(j['trainerId']),
      money: max(0, min(maxMoney, _asInt(j['money'], 3000))),
      coins: max(0, min(maxCoins, _asInt(j['coins']))),
      badges: savedBadges,
      dexSeen: seen,
      dexOwned: owned,
      playTimeSeconds: _asInt(j['playTimeSeconds']),
      team: team,
      boxes: boxes,
      currentBox: _asInt(j['currentBox']).clamp(0, boxCount - 1),
      items: savedItems,
      flags: flags,
      options: mergedOptions,
      repelSteps: max(0, _asInt(j['repelSteps'])),
      safariBalls: max(0, _asInt(j['safariBalls'])),
      safariSteps: max(0, _asInt(j['safariSteps'])),
      daycareMon: daycareMon,
      daycareStartLevel: daycareStart,
      lastCenterMap: lastMap,
      lastCenterX: lastX,
      lastCenterY: lastY,
      hallOfFame: [
        for (final h in (j['hallOfFame'] as List? ?? const [])) _asMap(h)
      ],
    );
  }

  int itemCount(String id) => items[id] ?? 0;

  /// Itens agrupados por bolso (items, balls, key, ...), ignorando zeros.
  Map<String, Map<String, int>> get pockets {
    final out = <String, Map<String, int>>{};
    for (final entry in items.entries) {
      if (entry.value <= 0) continue;
      final pocket = Data.items[entry.key]?.pocket ?? 'items';
      (out[pocket] ??= <String, int>{})[entry.key] = entry.value;
    }
    return out;
  }

  Map<String, int> pocket(String id) => pockets[id] ?? const {};

  void addItem(String id, int n) {
    if (n <= 0) return;
    items[id] = itemCount(id) + n;
  }

  /// Soma moedas do Cassino respeitando o teto da COIN CASE.
  void addCoins(int n) {
    if (n <= 0) return;
    coins = min(maxCoins, coins + n);
  }

  /// Subtrai moedas (aposta); devolve `false` se não houver saldo.
  bool spendCoins(int n) {
    if (n <= 0 || coins < n) return false;
    coins -= n;
    return true;
  }

  bool get hasCoinCase => itemCount('coin_case') > 0;

  bool useItem(String id) {
    if (itemCount(id) <= 0) return false;
    items[id] = itemCount(id) - 1;
    return true;
  }

  bool get repelActive => repelSteps > 0;

  /// Nível da primeira criatura não desmaiada (0 sem time válido).
  int get leadLevel {
    for (final c in team) {
      if (!c.fainted) return c.level;
    }
    return 0;
  }

  /// Repelente bloqueia selvagens abaixo do líder (regra FireRed).
  bool repelBlocks(int wildLevel) => repelActive && wildLevel < leadLevel;

  /// Consome [id] e ativa a proteção; devolve os passos aplicados (0 se falhar).
  int applyRepel(String id) {
    final steps = Data.items[id]?.repelSteps ?? 0;
    if (steps <= 0 || !useItem(id)) return 0;
    repelSteps = max(repelSteps, steps);
    return steps;
  }

  /// Um passo andado no mundo consome um passo de Repelente.
  void tickRepel() {
    if (repelSteps > 0) repelSteps--;
  }

  void healAll() {
    for (final c in team) {
      c.heal();
    }
  }

  void addMoney(int amount) => money = min(maxMoney, max(0, money + amount));

  bool spendMoney(int amount) {
    if (money < amount) return false;
    money -= amount;
    return true;
  }

  bool hasBadge(int index) => (badges & (1 << index)) != 0;

  void setBadge(int index) => badges |= 1 << index;

  /// Quantidade de insígnias conquistadas (bitmask `badges`).
  int get badgeCount {
    var n = 0;
    var bits = badges;
    while (bits != 0) {
      n += bits & 1;
      bits >>= 1;
    }
    return n;
  }

  void registerSeen(String speciesId) => dexSeen.add(speciesId);

  void registerOwned(String speciesId) {
    dexSeen.add(speciesId);
    dexOwned.add(speciesId);
  }

  /// Alias de leitura/escrita usado pelo GPDex: capturado ≠ apenas visto.
  Set<String> get dexCaught => dexOwned;
  set dexCaught(Set<String> value) => dexOwned = value;

  void registerCaught(String speciesId) => registerOwned(speciesId);

  /// Adiciona à equipe ou à caixa atual (criando/avançando caixas se preciso).
  /// Retorna o número da caixa (0-based) ou -1 se entrou na equipe.
  int addCreature(Creature c) {
    registerOwned(c.speciesId);
    if (team.length < 6) {
      team.add(c);
      return -1;
    }
    for (var i = 0; i < boxes.length; i++) {
      final idx = (currentBox + i) % boxes.length;
      if (boxes[idx].length < boxSize) {
        boxes[idx].add(c);
        currentBox = idx;
        return idx;
      }
    }
    throw StateError('Todas as caixas estão cheias.');
  }

  /// Possui alguma criatura da espécie na equipe ou nas caixas.
  bool hasSpecies(String speciesId) {
    if (speciesId.isEmpty) return false;
    if (team.any((c) => c.speciesId == speciesId)) return true;
    return boxes.any((b) => b.any((c) => c.speciesId == speciesId));
  }

  /// Remove uma criatura da espécie (caixas primeiro).
  bool removeSpecies(String speciesId) {
    for (final box in boxes) {
      final i = box.indexWhere((c) => c.speciesId == speciesId);
      if (i >= 0) {
        box.removeAt(i);
        return true;
      }
    }
    final i = team.indexWhere((c) => c.speciesId == speciesId);
    if (i >= 0) {
      team.removeAt(i);
      return true;
    }
    return false;
  }
}

// Lê, grava e apaga os slots de save do jogo.
class SaveService {
  SaveService._();

  static SaveStorage storage = SharedPreferencesSaveStorage();
  static const slotCount = 3;
  static const _slotPrefix = 'gpmon_save_v2_slot';

  /// Versão de um save antigo descartado na última leitura (aviso para a UI).
  static int? lastDiscardedSaveVersion;

  static String _slotKey(int slot) => '$_slotPrefix$slot';

  static Future<bool> hasSave() async {
    for (var i = 0; i < slotCount; i++) {
      if (await storage.read(_slotKey(i)) != null) return true;
    }
    return false;
  }

  static Future<List<SaveSlotInfo?>> listSlots() async {
    final out = <SaveSlotInfo?>[];
    for (var i = 0; i < slotCount; i++) {
      out.add(await slotInfo(i));
    }
    return out;
  }

  // Lê a prévia de um slot, tentando o backup se falhar.
  static Future<SaveSlotInfo?> slotInfo(int slot) async {
    var raw = await storage.read(_slotKey(slot));
    var state = _decodeSafe(raw);
    if (state == null) {
      raw = await storage.readBackup(_slotKey(slot));
      state = _decodeSafe(raw);
    }
    if (state == null || raw == null) return null;
    return SaveSlotInfo(
      slot: slot,
      playerName: state.playerName,
      badges: state.badges,
      playTimeSeconds: state.playTimeSeconds,
      seen: state.dexSeen.length,
      owned: state.dexOwned.length,
      teamSize: state.team.length,
      money: state.money,
      savedAt: _savedAt(raw),
    );
  }

  /// Remove slots cujo conteúdo principal e backup são ilegíveis ou de uma
  /// versão antiga (< v6), registrando a versão descartada para aviso na UI.
  static Future<void> purgeInvalidSlots() async {
    for (var i = 0; i < slotCount; i++) {
      final key = _slotKey(i);
      try {
        final raw = await storage.read(key);
        if (raw == null) continue;
        if (_decodeSafe(raw) != null) continue;
        final backup = await storage.readBackup(key);
        if (backup != null && _decodeSafe(backup) != null) continue;
        await delete(i);
      } catch (_) {}
    }
  }

  // Guarda o estado com data e checksum de integridade.
  static Future<bool> save(GameState s, {int slot = 0}) async {
    if (slot < 0 || slot >= slotCount) return false;
    try {
      final state = s.toJson();
      final envelope = jsonEncode({
        'savedAt': DateTime.now().millisecondsSinceEpoch,
        'checksum': _checksum(jsonEncode(state)),
        'state': state,
      });
      await storage.write(_slotKey(slot), envelope);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<GameState?> load({int slot = 0}) async {
    if (slot < 0 || slot >= slotCount) return null;
    try {
      final raw = await storage.read(_slotKey(slot));
      final state = _decodeSafe(raw);
      if (state != null) return state;

      // Principal ausente/corrompido: tenta o backup atômico (`.bak`).
      final backup = _decodeSafe(await storage.readBackup(_slotKey(slot)));
      if (backup != null) return backup;

      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> delete(int slot) async {
    if (slot < 0 || slot >= slotCount) return false;
    try {
      await storage.delete(_slotKey(slot));
      return true;
    } catch (_) {
      return false;
    }
  }

  static GameState? _decodeSafe(String? raw) {
    if (raw == null) return null;
    try {
      return _decodeState(raw);
    } catch (_) {
      return null;
    }
  }

  static GameState? _decodeState(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    final map = Map<String, dynamic>.from(decoded);
    final stateJson = map['state'];
    final state = stateJson is Map ? Map<String, dynamic>.from(stateJson) : map;
    final version = _asInt(state['saveVersion'], 1);
    if (version < GameState.minReadableSaveVersion) {
      lastDiscardedSaveVersion = version;
      return null;
    }
    if (version > GameState.currentSaveVersion) return null;
    // O save v6+ exige envelope + checksum FNV-1a válido; remover o campo ou
    // gravar o estado solto não pode contornar a verificação.
    final checksum = map['checksum'];
    if (stateJson is! Map ||
        checksum is! num ||
        checksum.toInt() != _checksum(jsonEncode(state))) {
      return null;
    }
    return GameState.fromJson(state);
  }

  // Calcula um hash simples para detectar save alterado.
  static int _checksum(String text) {
    var hash = 0x811c9dc5;
    for (final unit in text.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }

  static int _savedAt(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map && decoded['savedAt'] is num) {
        return (decoded['savedAt'] as num).toInt();
      }
    } catch (_) {}
    return 0;
  }
}
