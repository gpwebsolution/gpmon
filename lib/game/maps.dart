/// Definição dos mapas, NPCs, placas e portais.
library;
import 'data.dart';
import 'models.dart';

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
}

enum NpcRole { talk, nurse, prof, trainer }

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
  final List<Creature> Function(GameState)? team;

  NpcDef({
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
    this.team,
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

class MapDef {
  final String id;
  final String name;
  final List<String> rows;
  final List<Warp> warps;
  final List<NpcDef> npcs;
  final Map<String, String> signs; // "x,y" -> texto
  final List<String> wildPool;
  final int wildMin, wildMax;

  MapDef({
    required this.id,
    required this.name,
    required this.rows,
    this.warps = const [],
    this.npcs = const [],
    this.signs = const {},
    this.wildPool = const [],
    this.wildMin = 3,
    this.wildMax = 5,
  });

  int get width => rows.first.length;
  int get height => rows.length;

  String charAt(int x, int y) => rows[y][x];

  static const _tileIndex = {
    '.': 0, ',': 1, '_': 2, '~': 3, 'T': 4, 'W': 5, 'R': 6, 'D': 7,
    'f': 8, 'S': 9, '*': 10, '=': 11, 'H': 12, 'r': 13, 'B': 14, 'b': 15,
  };
  static const _solid = {'~', 'T', 'W', 'R', 'S', '=', 'B', 'b'};

  static int tileIndex(String ch) => _tileIndex[ch] ?? 0;

  bool inBounds(int x, int y) => x >= 0 && y >= 0 && x < width && y < height;
  bool isSolid(int x, int y) => _solid.contains(charAt(x, y));
  bool isTallGrass(int x, int y) => charAt(x, y) == ',';

  Warp? warpAt(int x, int y) {
    for (final w in warps) {
      if (w.x == x && w.y == y) return w;
    }
    return null;
  }
}

class Maps {
  static final Map<String, MapDef> all = _build();

  static MapDef get(String id) => all[id]!;

  static Map<String, MapDef> _build() {
    final village = MapDef(
      id: 'village',
      name: 'Vila Origem',
      rows: const [
        'TTTTTTTTT__TTTTTTTTT',
        'T........__........T',
        'T..*.....__........T',
        'T..RRR...__..RRRRR.T',
        'T..RRR...__..RRRRR.T',
        'T..WDW...__..WWDWW.T',
        'T...____________...T',
        'T......S...........T',
        'T................*.T',
        'T..RRR.......~~~~~.T',
        'T..RRR.......~~~~~.T',
        'T..WDW.......~~~~~.T',
        'T......S.....~~~~~.T',
        'T..................T',
        'T.*..........*.....T',
        'TTTTTTTTTTTTTTTTTTTT',
      ],
      warps: const [
        Warp(4, 5, 'home', 3, 5, Dir.up),
        Warp(15, 5, 'lab', 4, 6, Dir.up),
        Warp(4, 11, 'center', 3, 4, Dir.up),
        Warp(9, 0, 'route1', 9, 18, Dir.up,
            requires: 'starter',
            blockedText: 'Ainda não é seguro sair sem uma criatura! Fale com o Professor no laboratório.'),
        Warp(10, 0, 'route1', 10, 18, Dir.up,
            requires: 'starter',
            blockedText: 'Ainda não é seguro sair sem uma criatura! Fale com o Professor no laboratório.'),
      ],
      signs: const {
        '7,7': 'VILA ORIGEM - Onde toda grande aventura começa.',
        '7,12': 'CENTRO DE CURA - Cuidamos das suas criaturas!',
      },
      npcs: [
        NpcDef(
          id: 'v1', x: 9, y: 8, sprite: 'villager',
          lines: ['A Rota 1 fica ao norte da vila.', 'Na grama alta vivem criaturas selvagens!'],
        ),
        NpcDef(
          id: 'v2', x: 12, y: 13, sprite: 'trainer', dir: Dir.left,
          lines: ['Dizem que a Esfera pega mais fácil quando a criatura está fraca.'],
        ),
      ],
    );

    final home = MapDef(
      id: 'home',
      name: 'Sua Casa',
      rows: const [
        'WWWWWWWW',
        'WBBffbbW',
        'WffffffW',
        'WffrrffW',
        'WffrrffW',
        'WffffffW',
        'WWWDWWWW',
      ],
      warps: const [Warp(3, 6, 'village', 4, 6, Dir.down)],
      npcs: [
        NpcDef(
          id: 'mom', x: 5, y: 2, sprite: 'villager',
          lines: [
            'Filho! O Professor Carvalho quer te ver no laboratório.',
            'Fica à direita aqui na vila. Boa sorte na aventura!',
          ],
        ),
      ],
    );

    final lab = MapDef(
      id: 'lab',
      name: 'Laboratório',
      rows: const [
        'WWWWWWWWWW',
        'WBBBffBBBW',
        'WffffffffW',
        'WffffffffW',
        'WfffrrfffW',
        'WffffffffW',
        'WffffffffW',
        'WWWWDWWWWW',
      ],
      warps: const [Warp(4, 7, 'village', 15, 6, Dir.down)],
      npcs: [
        NpcDef(id: 'prof', x: 4, y: 2, sprite: 'prof', role: NpcRole.prof, name: 'Prof. Carvalho'),
      ],
    );

    final center = MapDef(
      id: 'center',
      name: 'Centro de Cura',
      rows: const [
        'WWWWWWWW',
        'WBfHHfBW',
        'WffffffW',
        'WffrrffW',
        'WffffffW',
        'WWWDWWWW',
      ],
      warps: const [Warp(3, 5, 'village', 4, 12, Dir.down)],
      npcs: [
        NpcDef(id: 'nurse', x: 3, y: 2, sprite: 'nurse', role: NpcRole.nurse, name: 'Enfermeira'),
      ],
    );

    List<Creature> rivalTeam(GameState s) {
      final starter = s.flags
          .firstWhere((f) => f.startsWith('starter:'), orElse: () => 'starter:brasito')
          .substring(8);
      return [Creature.create(Data.rivalPickFor(starter), 5)];
    }

    final route1 = MapDef(
      id: 'route1',
      name: 'Rota 1',
      rows: const [
        'TTTTTTTTTTTTTTTTTTTT',
        'T,,,,....__....,,,,T',
        'T,,,,....__....,,,,T',
        'T..,,....__....,,..T',
        'T..,,....__.......*T',
        'T........__........T',
        'TTT======__======TTT',
        'T..,,,,..__..,,,...T',
        'T..,,,,,.__.,,,,...T',
        'T..,,,,,.__........T',
        'T........__........T',
        'T.~~~~...__....TT..T',
        'T.~~~~...__....TT..T',
        'T.~~~~.,,__,,......T',
        'T......,,__,,......T',
        'T..*...,,__,,..*...T',
        'T........__........T',
        'T......S.__........T',
        'TTTTTTTTT__TTTTTTTTT',
        'TTTTTTTTT__TTTTTTTTT',
      ],
      warps: const [
        Warp(9, 19, 'village', 9, 1, Dir.down),
        Warp(10, 19, 'village', 10, 1, Dir.down),
      ],
      signs: const {
        '7,17': 'ROTA 1 - Cuidado com a grama alta! Criaturas selvagens à vista.',
      },
      wildPool: const ['folhinha', 'gotinha', 'brasito'],
      wildMin: 3,
      wildMax: 5,
      npcs: [
        NpcDef(
          id: 'rival', x: 9, y: 10, dir: Dir.down, sprite: 'rival', role: NpcRole.trainer,
          name: 'Rival Davi', sight: 3,
          lines: ['Ei! Eu sou o Davi, seu rival!', 'Vamos ver quem é o melhor treinador!'],
          afterLines: ['Perdi... Você é forte!', 'Vou treinar bastante e voltar mais forte!'],
          team: rivalTeam,
        ),
        NpcDef(
          id: 'caio', x: 4, y: 8, dir: Dir.right, sprite: 'trainer', role: NpcRole.trainer,
          name: 'Treinador Caio', sight: 4,
          lines: ['Seus olhos cruzaram com os meus!', 'Agora você vai ter que lutar!'],
          afterLines: ['Nossa! Você me derrotou!'],
          team: (_) => [Creature.create('folhinha', 4), Creature.create('gotinha', 4)],
        ),
        NpcDef(
          id: 'lider', x: 9, y: 2, dir: Dir.down, sprite: 'prof', role: NpcRole.trainer,
          name: 'Líder Rocha', sight: 4,
          lines: ['Eu sou o Líder Rocha, guardião da Rota 1!', 'Mostre a força da sua equipe!'],
          afterLines: [
            'Incrível! Você venceu o desafio da Rota 1!',
            'PARABÉNS! Você é um verdadeiro Mestre GPMON!',
          ],
          team: (_) => [Creature.create('folhinha', 7), Creature.create('gotinha', 8)],
        ),
      ],
    );

    return {
      for (final m in [village, home, lab, center, route1]) m.id: m,
    };
  }
}
