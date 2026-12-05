/// Modelos de dados persistentes: criaturas, inventário e estado do jogo.
library;
import 'dart:convert';
import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import 'data.dart';

class MoveSlot {
  final String id;
  int pp;
  MoveSlot(this.id, this.pp);
  Move get move => Data.moves[id]!;
  Map<String, dynamic> toJson() => {'id': id, 'pp': pp};
  factory MoveSlot.fromJson(Map<String, dynamic> j) =>
      MoveSlot(j['id'] as String, j['pp'] as int);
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

  /// Determinant Values (0..15) — variam por indivíduo.
  int dvHp, dvAtk, dvDef, dvSpd;

  /// Effort Values (0..252) — ganhos ao derrotar criaturas.
  int evHp, evAtk, evDef, evSpd;

  Creature({
    required this.speciesId,
    required this.level,
    required this.xp,
    required this.hp,
    required this.moves,
    this.status = Status.none,
    this.sleepTurns = 0,
    this.dvHp = 8,
    this.dvAtk = 8,
    this.dvDef = 8,
    this.dvSpd = 8,
    this.evHp = 0,
    this.evAtk = 0,
    this.evDef = 0,
    this.evSpd = 0,
  });

  factory Creature.create(String speciesId, int level) {
    final sp = Data.species[speciesId]!;
    final ids = <String>[];
    for (final l in sp.learnset) {
      if (l.level <= level && !ids.contains(l.move)) ids.add(l.move);
    }
    final last = ids.length > 4 ? ids.sublist(ids.length - 4) : ids;
    final r = Random();
    int dv() => r.nextInt(16);
    final c = Creature(
      speciesId: speciesId,
      level: level,
      xp: Data.xpForLevel(level, sp.growth),
      hp: 1,
      moves: [for (final id in last) MoveSlot(id, Data.moves[id]!.pp)],
      dvHp: dv(),
      dvAtk: dv(),
      dvDef: dv(),
      dvSpd: dv(),
    );
    c.hp = c.maxHp;
    return c;
  }

  Species get species => Data.species[speciesId]!;
  String get name => species.name;
  ElementType get type => species.type;
  Growth get growth => species.growth;

  static int _clampEv(int v) => v.clamp(0, 252);
  static int _clampDv(int v) => v.clamp(0, 15);

  int _stat(int base, int dv, int ev) =>
      ((base * 2 + _clampDv(dv) + _clampEv(ev) ~/ 4) * level) ~/ 100 + 5;
  int get maxHp =>
      ((species.hp * 2 + _clampDv(dvHp) + _clampEv(evHp) ~/ 4) * level) ~/ 100 +
      level +
      10;
  int get attack => _stat(species.atk, dvAtk, evAtk);
  int get defense => _stat(species.def, dvDef, evDef);
  int get speed => _stat(species.spd, dvSpd, evSpd);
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
        'dvh': dvHp,
        'dva': dvAtk,
        'dvd': dvDef,
        'dvs': dvSpd,
        'evh': evHp,
        'eva': evAtk,
        'evd': evDef,
        'evs': evSpd,
      };

  factory Creature.fromJson(Map<String, dynamic> j) => Creature(
        speciesId: j['species'] as String,
        level: j['level'] as int,
        xp: j['xp'] as int,
        hp: j['hp'] as int,
        moves: [
          for (final m in (j['moves'] as List))
            MoveSlot.fromJson(Map<String, dynamic>.from(m as Map))
        ],
        status: Status.values.firstWhere(
          (s) => s.name == (j['status'] ?? 'none'),
          orElse: () => Status.none,
        ),
        sleepTurns: (j['sleep'] as int?) ?? 0,
        dvHp: (j['dvh'] as int?) ?? 8,
        dvAtk: (j['dva'] as int?) ?? 8,
        dvDef: (j['dvd'] as int?) ?? 8,
        dvSpd: (j['dvs'] as int?) ?? 8,
        evHp: (j['evh'] as int?) ?? 0,
        evAtk: (j['eva'] as int?) ?? 0,
        evDef: (j['evd'] as int?) ?? 0,
        evSpd: (j['evs'] as int?) ?? 0,
      );
}

class GameState {
  String mapId;
  int x;
  int y;
  int dir; // índice de Dir
  List<Creature> team;
  List<Creature> box;
  Map<String, int> items;
  Set<String> flags;
  String healMap;
  int healX;
  int healY;

  GameState({
    required this.mapId,
    required this.x,
    required this.y,
    required this.dir,
    required this.team,
    required this.box,
    required this.items,
    required this.flags,
    required this.healMap,
    required this.healX,
    required this.healY,
  });

  factory GameState.newGame() => GameState(
        mapId: 'home',
        x: 3,
        y: 4,
        dir: 0,
        team: [],
        box: [],
        items: {'potion': 3, 'superpotion': 1, 'ball': 5},
        flags: {},
        healMap: 'village',
        healX: 4,
        healY: 12,
      );

  Map<String, dynamic> toJson() => {
        'mapId': mapId,
        'x': x,
        'y': y,
        'dir': dir,
        'team': [for (final c in team) c.toJson()],
        'box': [for (final c in box) c.toJson()],
        'items': items,
        'flags': flags.toList(),
        'healMap': healMap,
        'healX': healX,
        'healY': healY,
      };

  factory GameState.fromJson(Map<String, dynamic> j) => GameState(
        mapId: j['mapId'] as String,
        x: j['x'] as int,
        y: j['y'] as int,
        dir: j['dir'] as int,
        team: [
          for (final c in (j['team'] as List))
            Creature.fromJson(Map<String, dynamic>.from(c as Map))
        ],
        box: [
          for (final c in (j['box'] as List))
            Creature.fromJson(Map<String, dynamic>.from(c as Map))
        ],
        items: Map<String, int>.from(j['items'] as Map),
        flags: Set<String>.from(j['flags'] as List),
        healMap: j['healMap'] as String,
        healX: j['healX'] as int,
        healY: j['healY'] as int,
      );

  int itemCount(String id) => items[id] ?? 0;
  void addItem(String id, int n) => items[id] = itemCount(id) + n;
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
}

class SaveService {
  static const _key = 'gpmon_save_v1';
  static const _legacyKey = 'lumina_quest_save_v1';

  static Future<bool> hasSave() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.containsKey(_key) || p.containsKey(_legacyKey);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> save(GameState s) async {
    try {
      final p = await SharedPreferences.getInstance();
      final ok = await p.setString(_key, jsonEncode(s.toJson()));
      if (p.containsKey(_legacyKey)) await p.remove(_legacyKey);
      return ok;
    } catch (_) {
      return false;
    }
  }

  static Future<GameState?> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      var raw = p.getString(_key);
      if (raw == null) {
        raw = p.getString(_legacyKey);
        if (raw != null) {
          await p.setString(_key, raw);
          await p.remove(_legacyKey);
        }
      }
      if (raw == null) return null;
      return GameState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}
