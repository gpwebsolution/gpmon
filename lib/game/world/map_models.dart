/// Modelos de mapa carregados dos JSON em assets/maps (formato Tiled).
library;

enum Dir { down, up, left, right }

extension DirX on Dir {
  int get dx => switch (this) { Dir.left => -1, Dir.right => 1, _ => 0 };
  int get dy => switch (this) { Dir.up => -1, Dir.down => 1, _ => 0 };
  Dir get opposite => switch (this) {
        Dir.down => Dir.up,
        Dir.up => Dir.down,
        Dir.left => Dir.right,
        Dir.right => Dir.left,
      };

  static Dir fromName(String? name) => switch (name) {
        'up' => Dir.up,
        'left' => Dir.left,
        'right' => Dir.right,
        _ => Dir.down,
      };
}

enum NpcRole { talk, nurse, prof, trainer, shop, pc, dex, trigger }

extension NpcRoleX on NpcRole {
  static NpcRole fromName(String? name) => switch (name) {
        'nurse' => NpcRole.nurse,
        'prof' => NpcRole.prof,
        'trainer' => NpcRole.trainer,
        'shop' => NpcRole.shop,
        'pc' => NpcRole.pc,
        'dex' => NpcRole.dex,
        'trigger' => NpcRole.trigger,
        _ => NpcRole.talk,
      };
}

class NpcDef {
  final String id;
  final int x, y;
  final Dir dir;
  final String sprite;
  final NpcRole role;
  final String name;
  final List<String> lines;
  final List<String> afterLines;
  final int sight;
  final String? script;
  final String? trainerId;
  final Map<String, dynamic> properties;

  const NpcDef({
    required this.id,
    required this.x,
    required this.y,
    this.dir = Dir.down,
    this.sprite = 'villager',
    this.role = NpcRole.talk,
    this.name = '',
    this.lines = const [],
    this.afterLines = const [],
    this.sight = 0,
    this.script,
    this.trainerId,
    this.properties = const {},
  });
}

class Warp {
  final int x, y;
  final String toMap;
  final int toX, toY;
  final Dir toDir;
  final String? requires; // flag exigida
  final String? blockedText;
  const Warp(this.x, this.y, this.toMap, this.toX, this.toY, this.toDir,
      {this.requires, this.blockedText});
}

class MapItemDef {
  final int x, y;
  final String itemId;
  final int count;
  final String? flag;
  final String? script;
  final bool hidden;
  const MapItemDef({
    required this.x,
    required this.y,
    required this.itemId,
    this.count = 1,
    this.flag,
    this.script,
    this.hidden = false,
  });
}

class TriggerDef {
  final int x, y;
  final int width, height;
  final String script;
  final String? onceFlag;

  /// Arte opcional desenhada sobre o gatilho (ex.: `plate`).
  final String? visual;
  const TriggerDef({
    required this.x,
    required this.y,
    required this.script,
    this.width = 1,
    this.height = 1,
    this.onceFlag,
    this.visual,
  });

  bool contains(int px, int py) =>
      px >= x && py >= y && px < x + width && py < y + height;
}

class MapDef {
  final String id;
  final String name;
  final int width, height;
  final int tileCount;

  /// Imagem do tileset (ex.: `tiles.png` ou `gen1.png`).
  final String tilesetImage;

  /// Colunas do atlas; 0 mantém o leiaute legado de linha única.
  final int tilesetColumns;

  /// Lado do tile no atlas em pixels.
  final int tilesetTileSize;

  final List<int> ground;
  final List<int> collision;
  final List<int> above;
  final List<int> shadow;
  final List<Warp> warps;
  final List<NpcDef> npcs;
  final Map<String, String> signs;
  final Map<String, String> signScripts;
  final Map<String, String> signTextIds;
  final List<MapItemDef> items;
  final List<TriggerDef> triggers;
  final List<String> wildPool;
  final int wildMin, wildMax;
  final int encounterRate;
  final String? encounterId;
  final String? rareEncounterId;
  final String? caveEncounterId;
  final String? surfEncounterId;
  final String? fishingEncounterId;
  final String bgm;

  /// Contexto visual da batalha: grass, water, cave ou gym.
  final String battleBg;
  final Map<String, dynamic> properties;

  const MapDef({
    required this.id,
    required this.name,
    required this.width,
    required this.height,
    this.tileCount = 0,
    this.tilesetImage = 'tiles.png',
    this.tilesetColumns = 0,
    this.tilesetTileSize = 16,
    required this.ground,
    required this.collision,
    required this.above,
    this.shadow = const [],
    this.warps = const [],
    this.npcs = const [],
    this.signs = const {},
    this.signScripts = const {},
    this.signTextIds = const {},
    this.items = const [],
    this.triggers = const [],
    this.wildPool = const [],
    this.wildMin = 3,
    this.wildMax = 5,
    this.encounterRate = 0,
    this.encounterId,
    this.rareEncounterId,
    this.caveEncounterId,
    this.surfEncounterId,
    this.fishingEncounterId,
    this.bgm = 'bgm_world',
    this.battleBg = 'grass',
    this.properties = const {},
  });

  int _idx(int x, int y) => y * width + x;

  bool inBounds(int x, int y) => x >= 0 && y >= 0 && x < width && y < height;

  int tileAt(int x, int y) => inBounds(x, y) ? ground[_idx(x, y)] : -1;

  int aboveAt(int x, int y) => inBounds(x, y) ? above[_idx(x, y)] : -1;

  int shadowAt(int x, int y) => inBounds(x, y) && shadow.length == ground.length
      ? shadow[_idx(x, y)]
      : -1;

  bool isSolid(int x, int y) => !inBounds(x, y) || collision[_idx(x, y)] != 0;

  bool isTallGrass(int x, int y) => tileAt(x, y) == 1;

  bool isWater(int x, int y) => tileAt(x, y) == 3;

  Warp? warpAt(int x, int y) {
    for (final w in warps) {
      if (w.x == x && w.y == y) return w;
    }
    return null;
  }

  NpcDef? npcAt(int x, int y) {
    for (final n in npcs) {
      if (n.x == x && n.y == y) return n;
    }
    return null;
  }

  MapItemDef? itemAt(int x, int y) {
    for (final i in items) {
      if (i.x == x && i.y == y) return i;
    }
    return null;
  }

  TriggerDef? triggerAt(int x, int y) {
    for (final t in triggers) {
      if (t.contains(x, y)) return t;
    }
    return null;
  }
}
