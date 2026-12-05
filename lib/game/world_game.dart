/// Mundo aberto renderizado com Flame: mapas em grade 16x16, jogador e NPCs.
import 'dart:math';
import 'dart:ui';
import 'package:flame/camera.dart';
import 'package:flame/components.dart';
import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'controller.dart';
import 'maps.dart';

class _Actor {
  int x, y;
  int toX, toY;
  Dir dir;
  double t = 0;
  bool moving = false;
  final String sprite;
  final NpcDef? def;
  _Actor(this.x, this.y, this.dir, this.sprite, {this.def})
      : toX = x,
        toY = y;

  double get drawX => x * 16.0 + (toX - x) * 16.0 * (moving ? t : 0);
  double get drawY => y * 16.0 + (toY - y) * 16.0 * (moving ? t : 0);
}

class _WorldView extends Component {
  final RpgGame game;
  _WorldView(this.game);
  @override
  void render(Canvas canvas) => game.renderWorld(canvas);
}

class RpgGame extends FlameGame {
  RpgGame(this.ctrl)
      : super(camera: CameraComponent.withFixedResolution(width: 160, height: 144));

  static const double stepTime = 0.2;

  final GameController ctrl;
  final Random _rng = Random();
  final Paint _paint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  late Image _tiles;
  final Map<String, Image> _sprites = {};
  late MapDef map;
  late _Actor player;
  List<_Actor> npcs = [];
  bool _ready = false;
  bool _pendingArrive = false;
  int _prevX = 0, _prevY = 0;

  @override
  Future<void> onLoad() async {
    _tiles = await images.load('tiles.png');
    for (final n in ['player', 'rival', 'villager', 'nurse', 'prof', 'trainer']) {
      _sprites[n] = await images.load('chars/$n.png');
    }
    camera.viewfinder.anchor = Anchor.center;
    final s = ctrl.state;
    _loadMap(s.mapId);
    var px = s.x, py = s.y;
    if (!map.inBounds(px, py) || map.isSolid(px, py)) {
      px = 1;
      py = 1;
    }
    player = _Actor(px, py, Dir.values[s.dir.clamp(0, 3)], 'player');
    _prevX = px;
    _prevY = py;
    world.add(_WorldView(this));
    _ready = true;
    _updateCamera();
    ctrl.onGameReady();
  }

  void _loadMap(String id) {
    map = Maps.get(id);
    ctrl.state.mapId = id;
    npcs = [
      for (final d in map.npcs) _Actor(d.x, d.y, d.dir, d.sprite, def: d),
    ];
  }

  // ------------------------------------------------------------ lógica
  @override
  void update(double dt) {
    super.update(dt);
    if (!_ready) return;
    dt = min(dt, 0.05);

    if (_pendingArrive && !ctrl.modal) {
      _pendingArrive = false;
      _arrived();
    }

    if (player.moving) {
      player.t += dt / stepTime;
      if (player.t >= 1) {
        player.t = 0;
        player.moving = false;
        player.x = player.toX;
        player.y = player.toY;
        if (ctrl.modal) {
          _pendingArrive = true;
        } else {
          _arrived();
        }
      }
    }

    if (!player.moving && !ctrl.modal && !_pendingArrive) {
      final d = ctrl.input.heldDir;
      if (d != null) {
        player.dir = d;
        final tx = player.x + d.dx, ty = player.y + d.dy;
        if (_canWalk(tx, ty)) {
          _prevX = player.x;
          _prevY = player.y;
          player.toX = tx;
          player.toY = ty;
          player.moving = true;
          player.t = 0;
        }
      }
    }
    _updateCamera();
  }

  bool _canWalk(int x, int y) {
    if (!map.inBounds(x, y) || map.isSolid(x, y)) return false;
    for (final n in npcs) {
      if (n.x == x && n.y == y) return false;
    }
    return true;
  }

  void _arrived() {
    final w = map.warpAt(player.x, player.y);
    if (w != null) {
      if (w.requires != null && !ctrl.state.flags.contains(w.requires)) {
        player.x = _prevX;
        player.y = _prevY;
        player.toX = _prevX;
        player.toY = _prevY;
        player.dir = player.dir.opposite;
        ctrl.showDialog([w.blockedText ?? '...']);
        return;
      }
      _warpTo(w.toMap, w.toX, w.toY, w.toDir);
      return;
    }

    for (final n in npcs) {
      final d = n.def!;
      if (d.role == NpcRole.trainer &&
          !ctrl.state.flags.contains('beat:${d.id}') &&
          _sees(n)) {
        ctrl.startTrainer(d);
        return;
      }
    }

    if (map.isTallGrass(player.x, player.y) &&
        map.wildPool.isNotEmpty &&
        ctrl.state.team.any((c) => !c.fainted) &&
        _rng.nextDouble() < 0.16) {
      ctrl.startWild(map);
    }
  }

  bool _sees(_Actor n) {
    final d = n.def!;
    final dx = player.x - n.x, dy = player.y - n.y;
    return switch (n.dir) {
      Dir.down => dy > 0 && dy <= d.sight && dx.abs() <= 1,
      Dir.up => dy < 0 && -dy <= d.sight && dx.abs() <= 1,
      Dir.right => dx > 0 && dx <= d.sight && dy.abs() <= 1,
      Dir.left => dx < 0 && -dx <= d.sight && dy.abs() <= 1,
    };
  }

  void _warpTo(String id, int x, int y, Dir d) {
    _loadMap(id);
    player
      ..x = x
      ..y = y
      ..toX = x
      ..toY = y
      ..dir = d
      ..moving = false
      ..t = 0;
    _prevX = x;
    _prevY = y;
    _updateCamera();
  }

  /// Usado após derrota para voltar ao Centro de Cura.
  void teleport(String id, int x, int y) => _warpTo(id, x, y, Dir.down);

  void interact() {
    if (!_ready || player.moving || ctrl.modal) return;
    final tx = player.x + player.dir.dx, ty = player.y + player.dir.dy;
    for (final n in npcs) {
      if (n.x == tx && n.y == ty) {
        n.dir = player.dir.opposite;
        ctrl.interactNpc(n.def!);
        return;
      }
    }
    final sign = map.signs['$tx,$ty'];
    if (sign != null) ctrl.showDialog([sign]);
  }

  /// Copia a posição atual para o estado salvável.
  void syncState() {
    final s = ctrl.state;
    s.mapId = map.id;
    s.x = player.x;
    s.y = player.y;
    s.dir = player.dir.index;
  }

  void _updateCamera() {
    final px = player.drawX + 8, py = player.drawY + 8;
    final mw = map.width * 16.0, mh = map.height * 16.0;
    final cx = mw <= 160 ? mw / 2 : px.clamp(80.0, mw - 80.0).toDouble();
    final cy = mh <= 144 ? mh / 2 : py.clamp(72.0, mh - 72.0).toDouble();
    camera.viewfinder.position = Vector2(cx, cy);
  }

  // ------------------------------------------------------------ desenho
  void renderWorld(Canvas canvas) {
    if (!_ready) return;
    final cam = camera.viewfinder.position;
    final x0 = max(0, ((cam.x - 80) / 16).floor());
    final x1 = min(map.width - 1, ((cam.x + 80) / 16).ceil());
    final y0 = max(0, ((cam.y - 72) / 16).floor());
    final y1 = min(map.height - 1, ((cam.y + 72) / 16).ceil());

    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final idx = MapDef.tileIndex(map.charAt(x, y));
        canvas.drawImageRect(
          _tiles,
          Rect.fromLTWH(idx * 16.0, 0, 16, 16),
          Rect.fromLTWH(x * 16.0, y * 16.0, 16, 16),
          _paint,
        );
      }
    }

    final actors = [...npcs, player]..sort((a, b) => a.drawY.compareTo(b.drawY));
    for (final a in actors) {
      final img = _sprites[a.sprite];
      if (img == null) continue;
      final frame = a.dir.index * 2 + (a.moving && a.t < 0.5 ? 1 : 0);
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(frame * 16.0, 0, 16, 16),
        Rect.fromLTWH(a.drawX, a.drawY, 16, 16),
        _paint,
      );
    }
  }
}
