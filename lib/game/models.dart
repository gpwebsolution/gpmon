/// Modelos de dados persistentes: criaturas, inventário e estado do jogo.
library;

import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'data.dart';
import 'save_storage.dart';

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

class MoveSlot {
  final String id;
  int pp;
  MoveSlot(this.id, this.pp);
  Move get move => Data.moves[id]!;
  Map<String, dynamic> toJson() => {'id': id, 'pp': pp};
  factory MoveSlot.fromJson(Map<String, dynamic> j) =>
      MoveSlot(_asString(j['id']), _asInt(j['pp'], 1));
}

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

  /// Variante rara ("brilhante") com paleta alternativa e som próprio.
  bool shiny;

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
    this.shiny = false,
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

  factory Creature.create(String speciesId, int level,
      {Random? rng, bool shiny = false}) {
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
      shiny: shiny,
    );
    c.hp = c.maxHp;
    return c;
  }

  Species get species => Data.species[speciesId]!;
  String get speciesName => species.name;
  String get name => nickname.isEmpty ? species.name : nickname;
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
      m.pp = m.move.pp;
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
        'shiny': shiny,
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
        shiny: j['shiny'] == true,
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

class GameState {
  static const currentSaveVersion = 2;
  static const boxCount = 12;
  static const boxSize = 20;

  /// Teto de dinheiro exibível no HUD (¥999.999).
  static const maxMoney = 999999;

  int saveVersion;
  String mapId;
  int x;
  int y;
  int dir; // índice de Dir

  String playerName;
  String rivalName;
  int trainerId;
  int money;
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
    required this.trainerId,
    required this.money,
    required this.badges,
    required this.dexSeen,
    required this.dexOwned,
    required this.playTimeSeconds,
    required this.options,
    required this.lastCenterMap,
    required this.lastCenterX,
    required this.lastCenterY,
    required this.hallOfFame,
  });

  factory GameState.newGame() {
    final boxes = [
      for (var i = 0; i < boxCount; i++) <Creature>[],
    ];
    return GameState(
      mapId: 'home_up',
      x: 3,
      y: 4,
      dir: 0,
      team: [],
      boxes: boxes,
      currentBox: 0,
      items: {'potion': 3, 'superpotion': 1, 'ball': 5},
      flags: {},
      playerName: 'JOGADOR',
      rivalName: 'DAVI',
      trainerId: Random().nextInt(99999),
      money: 3000,
      badges: 0,
      dexSeen: {},
      dexOwned: {},
      playTimeSeconds: 0,
      options: {
        'textSpeed': 'medium',
        'battleAnimations': true,
        'sound': true,
        'touchControls': false,
        'colorMode': 'gbc',
        'screenMode': 'default',
        'classicMode': false,
        'volumeMaster': 1.0,
        'volumeBgm': 0.55,
        'volumeSfx': 0.80,
      },
      lastCenterMap: 'village',
      lastCenterX: 4,
      lastCenterY: 12,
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
        'trainerId': trainerId,
        'money': money,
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
        'options': options,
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
        _asString(lastCenter['map'], _asString(j['healMap'], 'village'));
    final lastX = _asInt(lastCenter['x'], _asInt(j['healX'], 4));
    final lastY = _asInt(lastCenter['y'], _asInt(j['healY'], 12));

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

    final options = _asMap(j['options']);
    final mergedOptions = <String, dynamic>{
      'textSpeed': 'medium',
      'battleAnimations': true,
      'sound': true,
      'touchControls': false,
      'colorMode': 'gbc',
      'screenMode': 'default',
      'classicMode': false,
      'volumeMaster': 1.0,
      'volumeBgm': 0.55,
      'volumeSfx': 0.80,
      ...options,
    };

    return GameState(
      saveVersion: currentSaveVersion,
      mapId: _asString(j['mapId'], 'home'),
      x: _asInt(j['x'], 3),
      y: _asInt(j['y'], 4),
      dir: _asInt(j['dir']),
      playerName: _asString(j['playerName'], 'JOGADOR'),
      rivalName: _asString(j['rivalName'], 'DAVI'),
      trainerId: _asInt(j['trainerId']),
      money: max(0, min(maxMoney, _asInt(j['money'], 3000))),
      badges: _asInt(j['badges']),
      dexSeen: seen,
      dexOwned: owned,
      playTimeSeconds: _asInt(j['playTimeSeconds']),
      team: team,
      boxes: boxes,
      currentBox: _asInt(j['currentBox']).clamp(0, boxCount - 1),
      items: {
        for (final e in _asMap(j['items']).entries) e.key: _asInt(e.value)
      },
      flags: _asStringList(j['flags']).toSet(),
      options: mergedOptions,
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

  bool useItem(String id) {
    if (itemCount(id) <= 0) return false;
    items[id] = itemCount(id) - 1;
    return true;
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

  bool get hasPlayableCreature => team.any((c) => !c.fainted);
}

class SaveService {
  SaveService._();

  static SaveStorage storage = SharedPreferencesSaveStorage();
  static const slotCount = 3;
  static const _slotPrefix = 'gpmon_save_v2_slot';
  static const _legacyKeys = ['gpmon_save_v1', 'lumina_quest_save_v1'];

  static String _slotKey(int slot) => '$_slotPrefix$slot';

  static Future<bool> hasSave() async {
    for (var i = 0; i < slotCount; i++) {
      if (await storage.read(_slotKey(i)) != null) return true;
    }
    for (final key in _legacyKeys) {
      if (await _readLegacyRaw(key) != null) return true;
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

  static Future<SaveSlotInfo?> slotInfo(int slot) async {
    final raw = await storage.read(_slotKey(slot));
    if (raw == null) return null;
    try {
      final state = _decodeState(raw);
      if (state == null) return null;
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
    } catch (_) {
      return null;
    }
  }

  static Future<bool> save(GameState s, {int slot = 0}) async {
    if (slot < 0 || slot >= slotCount) return false;
    try {
      final envelope = jsonEncode({
        'savedAt': DateTime.now().millisecondsSinceEpoch,
        'state': s.toJson(),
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
      if (raw != null) return _decodeState(raw);

      // Migração de saves v1: só para o slot 0.
      if (slot == 0) {
        for (final key in _legacyKeys) {
          final legacy = await _readLegacyRaw(key);
          if (legacy == null) continue;
          final migrated = _decodeState(legacy);
          if (migrated == null) continue;
          await save(migrated, slot: 0);
          await _removeLegacy(key);
          return migrated;
        }
      }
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

  static GameState? _decodeState(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return null;
    final map = Map<String, dynamic>.from(decoded);
    final stateJson = map['state'];
    if (stateJson is Map) {
      return GameState.fromJson(Map<String, dynamic>.from(stateJson));
    }
    // Formato antigo: o JSON inteiro era o estado.
    return GameState.fromJson(map);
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

  static Future<String?> _readLegacyRaw(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(key);
    } catch (_) {
      return null;
    }
  }

  static Future<void> _removeLegacy(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } catch (_) {}
  }
}
