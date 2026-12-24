/// Modelos de mapa carregados dos JSON em assets/maps (formato Tiled).
library;

// Direções cardinais usadas por movimento e sprites.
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

// Papéis de NPC reconhecidos pelo carregador de mapas.
enum NpcRole { talk, nurse, prof, trainer, shop, pc, dex, trigger, pokeball }

extension NpcRoleX on NpcRole {
  static NpcRole fromName(String? name) => switch (name) {
        'nurse' => NpcRole.nurse,
        'prof' => NpcRole.prof,
        'trainer' => NpcRole.trainer,
        'shop' => NpcRole.shop,
        'pc' => NpcRole.pc,
        'dex' => NpcRole.dex,
        'trigger' => NpcRole.trigger,
        'pokeball' => NpcRole.pokeball,
        _ => NpcRole.talk,
      };
}

// NPC posicionado no mapa com falas e script opcional.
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

  /// Índice 1..3 nas três Poké Bolas do Laboratório do Carvalho.
  final int? starterIndex;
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
    this.starterIndex,
    this.properties = const {},
  });
}

// Transição de mapa acionada ao pisar num tile.
class Warp {
  final int x, y;
  final String toMap;
  final int toX, toY;
  final Dir toDir;
  final String? requires; // flag exigida
  final String? requiresItem; // item exigido
  final String? blockedText;
  const Warp(this.x, this.y, this.toMap, this.toX, this.toY, this.toDir,
      {this.requires, this.requiresItem, this.blockedText});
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

/// Árvore cortável do Red: o bloco 2×2 vira chão após usar CORTE.
class CutTree {
  /// Tile (16×16) em que o jogador precisa interagir (contém o tile $3D).
  final int x, y;

  /// Canto superior esquerdo do bloco 2×2 substituído.
  final int blockX, blockY;

  /// Novos índices de chão e colisão, na ordem TL, TR, BL, BR.
  final List<int> ground;
  final List<int> collision;

  const CutTree({
    required this.x,
    required this.y,
    required this.blockX,
    required this.blockY,
    required this.ground,
    required this.collision,
  });
}

/// Porta trocável em runtime (ex.: porta motorizada do Ginásio de Vermilion).
///
/// Guarda o bloco 2×2 fechado e o aberto já resolvidos no atlas.
class DoorBlock {
  final int x, y;
  final List<int> closedGround, closedCollision;
  final List<int> openGround, openCollision;

  const DoorBlock({
    required this.x,
    required this.y,
    required this.closedGround,
    required this.closedCollision,
    required this.openGround,
    required this.openCollision,
  });
}

/// Bloco 2×2 trocado quando um interruptor da Mansão Pokémon alterna.
class SwitchDoor {
  final int x, y;
  final List<int> offGround, offCollision;
  final List<int> onGround, onCollision;

  const SwitchDoor({
    required this.x,
    required this.y,
    required this.offGround,
    required this.offCollision,
    required this.onGround,
    required this.onCollision,
  });
}

/// Porta do Silph Co. aberta com a CARD KEY (bloco 2×2).
class CardKeyDoor {
  final int x, y;
  final String flag;
  final List<int> closedGround, closedCollision;
  final List<int> openGround, openCollision;

  const CardKeyDoor({
    required this.x,
    required this.y,
    required this.flag,
    required this.closedGround,
    required this.closedCollision,
    required this.openGround,
    required this.openCollision,
  });
}

/// Portão do Ginásio de Cinnabar destrancado ao acertar uma pergunta.
class GymGate {
  /// Índice 1–6; o Red usa `EVENT_CINNABAR_GYM_GATE1_UNLOCKED`…`GATE6`.
  final int index;
  final int x, y;
  final List<int> lockedGround, lockedCollision;
  final List<int> openGround, openCollision;

  const GymGate({
    required this.index,
    required this.x,
    required this.y,
    required this.lockedGround,
    required this.lockedCollision,
    required this.openGround,
    required this.openCollision,
  });
}

/// Evento oculto do Red: só dispara com A no tile à frente do jogador.///
/// As coordenadas já estão em tiles de 16×16; [arg] carrega o item (itens
/// ocultos), o índice da lixeira ou a direção exigida, conforme [function].
class HiddenEvent {
  final int x, y;
  final String function;
  final Object? arg;

  const HiddenEvent({
    required this.x,
    required this.y,
    required this.function,
    this.arg,
  });
}

// Estrutura completa de um mapa carregado do Tiled.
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
    this.caveEncounterId,
    this.surfEncounterId,
    this.fishingEncounterId,
    this.bgm = 'bgm_world',
    this.battleBg = 'grass',
    this.properties = const {},
  });

  // Converte coordenadas em índice linear da grade.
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

  /// Direção do salto quando `(x, y)` é um barranco (ledge) do Red.
  ///
  /// A lista vem do gerador (`data/tilesets/ledge_tiles.asm`); só existe em
  /// mapas `OVERWORLD`. `null` quando o tile não é barranco.
  Dir? ledgeAt(int x, int y) {
    final raw = properties['ledges'];
    if (raw is! List) return null;
    for (final entry in raw) {
      if (entry is List &&
          entry.length >= 3 &&
          (entry[0] as num?)?.toInt() == x &&
          (entry[1] as num?)?.toInt() == y) {
        return DirX.fromName(entry[2]?.toString());
      }
    }
    return null;
  }

  /// Árvore de CORTE em `(x, y)` ainda não removida, ou `null`.
  CutTree? cutTreeAt(int x, int y) {
    final raw = properties['cutTrees'];
    if (raw is! List) return null;
    for (final entry in raw) {
      if (entry is! List ||
          entry.length < 12 ||
          (entry[0] as num?)?.toInt() != x ||
          (entry[1] as num?)?.toInt() != y) {
        continue;
      }
      return CutTree(
        x: x,
        y: y,
        blockX: (entry[2] as num).toInt(),
        blockY: (entry[3] as num).toInt(),
        ground: [for (var i = 4; i < 8; i++) (entry[i] as num).toInt()],
        collision: [for (var i = 8; i < 12; i++) (entry[i] as num).toInt()],
      );
    }
    return null;
  }

  /// Substitui o bloco 2×2 da árvore por chão e a remove do mapa.
  void cutTree(CutTree tree) {
    for (var i = 0; i < 4; i++) {
      final x = tree.blockX + (i % 2);
      final y = tree.blockY + (i ~/ 2);
      if (!inBounds(x, y)) continue;
      ground[_idx(x, y)] = tree.ground[i];
      collision[_idx(x, y)] = tree.collision[i];
    }
    final raw = properties['cutTrees'];
    if (raw is List) {
      raw.removeWhere((entry) =>
          entry is List &&
          entry.length >= 4 &&
          (entry[2] as num?)?.toInt() == tree.blockX &&
          (entry[3] as num?)?.toInt() == tree.blockY);
    }
  }

  /// Porta trocável do mapa, ou `null`.
  DoorBlock? get door {
    final raw = properties['door'];
    if (raw is! List || raw.length < 18) return null;
    int at(int i) => (raw[i] as num).toInt();
    return DoorBlock(
      x: at(0),
      y: at(1),
      closedGround: [for (var i = 2; i < 6; i++) at(i)],
      closedCollision: [for (var i = 6; i < 10; i++) at(i)],
      openGround: [for (var i = 10; i < 14; i++) at(i)],
      openCollision: [for (var i = 14; i < 18; i++) at(i)],
    );
  }

  /// Aplica o estado da porta (fechada/aberta) ao chão e à colisão.
  void setDoor({required bool closed}) {
    final d = door;
    if (d == null) return;
    final groundTiles = closed ? d.closedGround : d.openGround;
    final collisionTiles = closed ? d.closedCollision : d.openCollision;
    for (var i = 0; i < 4; i++) {
      final x = d.x + (i % 2);
      final y = d.y + (i ~/ 2);
      if (!inBounds(x, y)) continue;
      ground[_idx(x, y)] = groundTiles[i];
      collision[_idx(x, y)] = collisionTiles[i];
    }
  }

  /// Interruptores da Mansão Pokémon: bloco 2×2 trocado conforme a flag.
  List<SwitchDoor> get switchDoors {
    final raw = properties['switchDoors'];
    if (raw is! List) return const [];
    int at(List e, int i) => (e[i] as num).toInt();
    return [
      for (final e in raw)
        if (e is List && e.length >= 18)
          SwitchDoor(
            x: at(e, 0),
            y: at(e, 1),
            offGround: [for (var i = 2; i < 6; i++) at(e, i)],
            offCollision: [for (var i = 6; i < 10; i++) at(e, i)],
            onGround: [for (var i = 10; i < 14; i++) at(e, i)],
            onCollision: [for (var i = 14; i < 18; i++) at(e, i)],
          ),
    ];
  }

  /// Aplica os blocos dos interruptores da Mansão (flag
  /// `EVENT_MANSION_SWITCH_ON`).
  void applySwitchDoors({required bool on}) {
    for (final d in switchDoors) {
      _patchBlock(
        d.x,
        d.y,
        on ? d.onGround : d.offGround,
        on ? d.onCollision : d.offCollision,
      );
    }
  }

  /// Portões do quiz do Ginásio de Cinnabar.
  List<GymGate> get gymGates {
    final raw = properties['gymGates'];
    if (raw is! List) return const [];
    int at(List e, int i) => (e[i] as num).toInt();
    return [
      for (final e in raw)
        if (e is List && e.length >= 19)
          GymGate(
            x: at(e, 0),
            y: at(e, 1),
            index: at(e, 2),
            lockedGround: [for (var i = 3; i < 7; i++) at(e, i)],
            lockedCollision: [for (var i = 7; i < 11; i++) at(e, i)],
            openGround: [for (var i = 11; i < 15; i++) at(e, i)],
            openCollision: [for (var i = 15; i < 19; i++) at(e, i)],
          ),
    ];
  }

  /// Aplica cada portão conforme a flag `EVENT_CINNABAR_GYM_GATE<n>_UNLOCKED`.
  void applyGymGates(Set<String> flags) {
    for (final gate in gymGates) {
      final open =
          flags.contains('EVENT_CINNABAR_GYM_GATE${gate.index}_UNLOCKED');
      _patchBlock(
        gate.x,
        gate.y,
        open ? gate.openGround : gate.lockedGround,
        open ? gate.openCollision : gate.lockedCollision,
      );
    }
  }

  /// Portas do Silph Co. destrancadas com a CARD KEY.
  List<CardKeyDoor> get cardKeyDoors {
    final raw = properties['cardKeyDoors'];
    if (raw is! List) return const [];
    int at(List e, int i) => (e[i] as num).toInt();
    return [
      for (final e in raw)
        if (e is List && e.length >= 19)
          CardKeyDoor(
            x: at(e, 0),
            y: at(e, 1),
            flag: e[2].toString(),
            closedGround: [for (var i = 3; i < 7; i++) at(e, i)],
            closedCollision: [for (var i = 7; i < 11; i++) at(e, i)],
            openGround: [for (var i = 11; i < 15; i++) at(e, i)],
            openCollision: [for (var i = 15; i < 19; i++) at(e, i)],
          ),
    ];
  }

  /// Aplica cada porta do Silph Co. conforme sua flag de destrancada.
  void applyCardKeyDoors(Set<String> flags) {
    for (final door in cardKeyDoors) {
      final open = flags.contains(door.flag);
      _patchBlock(
        door.x,
        door.y,
        open ? door.openGround : door.closedGround,
        open ? door.openCollision : door.closedCollision,
      );
    }
  }

  /// Porta do Silph Co. que contém o tile `(x, y)`, ou `null`.
  CardKeyDoor? cardKeyDoorAt(int x, int y) {
    for (final door in cardKeyDoors) {
      if (x >= door.x && x < door.x + 2 && y >= door.y && y < door.y + 2) {
        return door;
      }
    }
    return null;
  }

  /// Troca o bloco da porta para a versão aberta.
  void openCardKeyDoor(CardKeyDoor door) {
    _patchBlock(door.x, door.y, door.openGround, door.openCollision);
  }

  // Substitui bloco 2×2 no chão e na colisão.
  void _patchBlock(
      int x, int y, List<int> groundTiles, List<int> collisionTiles) {
    for (var i = 0; i < 4; i++) {
      final tx = x + (i % 2);
      final ty = y + (i ~/ 2);
      if (!inBounds(tx, ty)) continue;
      ground[_idx(tx, ty)] = groundTiles[i];
      collision[_idx(tx, ty)] = collisionTiles[i];
    }
  }

  /// Evento oculto em `(x, y)`, ou `null`.
  HiddenEvent? hiddenEventAt(int x, int y) {
    final raw = properties['hiddenEvents'];
    if (raw is! List) return null;
    for (final entry in raw) {
      if (entry is List &&
          entry.length >= 4 &&
          (entry[0] as num?)?.toInt() == x &&
          (entry[1] as num?)?.toInt() == y) {
        return HiddenEvent(
          x: x,
          y: y,
          function: entry[2].toString(),
          arg: entry[3],
        );
      }
    }
    return null;
  }

  /// Caminho forçado ao pisar num tile de seta (spinner), ou `null`.
  ///
  /// A sequência vem do gerador já na ordem de execução; cada caractere é
  /// U/D/L/R (cima/baixo/esquerda/direita).
  List<Dir>? spinnerAt(int x, int y) {
    final raw = properties['spinners'];
    if (raw is! List) return null;
    for (final entry in raw) {
      if (entry is! List ||
          entry.length < 3 ||
          (entry[0] as num?)?.toInt() != x ||
          (entry[1] as num?)?.toInt() != y) {
        continue;
      }
      final path = <Dir>[];
      for (final ch in entry[2].toString().split('')) {
        final d = switch (ch) {
          'U' => Dir.up,
          'D' => Dir.down,
          'L' => Dir.left,
          'R' => Dir.right,
          _ => null,
        };
        if (d != null) path.add(d);
      }
      return path.isEmpty ? null : path;
    }
    return null;
  }

  /// Cavernas com a paleta escura do Red até o jogador usar FLASH.
  ///
  /// Só a Caverna de Pedra usa `wMapPalOffset` no pokered
  /// (`home/overworld.asm`), então 1F/B1F ficam escuras e o Centro Pokémon
  /// interno continua iluminado.
  bool get isDark => switch (properties['mapConst']?.toString()) {
        'ROCK_TUNNEL_1F' || 'ROCK_TUNNEL_B1F' => true,
        _ => false,
      };

  // Procura warp exatamente na coordenada informada.
  Warp? warpAt(int x, int y) {
    for (final w in warps) {
      if (w.x == x && w.y == y) return w;
    }
    return null;
  }

  // Procura item de mapa exatamente na coordenada.
  MapItemDef? itemAt(int x, int y) {
    for (final i in items) {
      if (i.x == x && i.y == y) return i;
    }
    return null;
  }

  // Encontra gatilho cuja área contém a coordenada.
  TriggerDef? triggerAt(int x, int y) {
    for (final t in triggers) {
      if (t.contains(x, y)) return t;
    }
    return null;
  }
}
