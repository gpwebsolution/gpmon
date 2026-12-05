/// Mundo aberto renderizado com Flame: mapas em grade 16x16, jogador e NPCs.
library;
import 'dart:math';
import 'dart:ui';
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
  late _Actor _player;
  List<_Actor> _npcs = [];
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
    _player = _Actor(px, py, Dir.values[s.dir.clamp(0, 3)], 'player');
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
    _npcs = [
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

    if (_player.moving) {
      _player.t += dt / stepTime;
      if (_player.t >= 1) {
        _player.t = 0;
        _player.moving = false;
        _player.x = _player.toX;
        _player.y = _player.toY;
        if (ctrl.modal) {
          _pendingArrive = true;
        } else {
          _arrived();
        }
      }
    }

    if (!_player.moving && !ctrl.modal && !_pendingArrive) {
      final d = ctrl.input.heldDir;
      if (d != null) {
        _player.dir = d;
        final tx = _player.x + d.dx, ty = _player.y + d.dy;
        if (_canWalk(tx, ty)) {
          _prevX = _player.x;
          _prevY = _player.y;
          _player.toX = tx;
          _player.toY = ty;
          _player.moving = true;
          _player.t = 0;
        }
      }
    }
    _updateCamera();
  }

  bool _canWalk(int x, int y) {
    if (!map.inBounds(x, y) || map.isSolid(x, y)) return false;
    for (final n in _npcs) {
      if (n.x == x && n.y == y) return false;
    }
    return true;
  }

  void _arrived() {
    final w = map.warpAt(_player.x, _player.y);
    if (w != null) {
      if (w.requires != null && !ctrl.state.flags.contains(w.requires)) {
        _player.x = _prevX;
        _player.y = _prevY;
        _player.toX = _prevX;
        _player.toY = _prevY;
        _player.dir = _player.dir.opposite;
        ctrl.showDialog([w.blockedText ?? '...']);
        return;
      }
      _warpTo(w.toMap, w.toX, w.toY, w.toDir);
      return;
    }

    for (final n in _npcs) {
      final d = n.def!;
      if (d.role == NpcRole.trainer &&
          !ctrl.state.flags.contains('beat:${d.id}') &&
          _sees(n)) {
        ctrl.startTrainer(d);
        return;
      }
    }

    if (map.isTallGrass(_player.x, _player.y) &&
        map.wildPool.isNotEmpty &&
        ctrl.state.team.any((c) => !c.fainted) &&
        _rng.nextDouble() < 0.16) {
      ctrl.startWild(map);
    }
  }

  bool _sees(_Actor n) {
    final d = n.def!;
    final dx = _player.x - n.x, dy = _player.y - n.y;
    return switch (n.dir) {
      Dir.down => dy > 0 && dy <= d.sight && dx.abs() <= 1,
      Dir.up => dy < 0 && -dy <= d.sight && dx.abs() <= 1,
      Dir.right => dx > 0 && dx <= d.sight && dy.abs() <= 1,
      Dir.left => dx < 0 && -dx <= d.sight && dy.abs() <= 1,
    };
  }

  void _warpTo(String id, int x, int y, Dir d) {
    _loadMap(id);
    _player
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
    if (!_ready || _player.moving || ctrl.modal) return;
    final tx = _player.x + _player.dir.dx, ty = _player.y + _player.dir.dy;
    for (final n in _npcs) {
      if (n.x == tx && n.y == ty) {
        n.dir = _player.dir.opposite;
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
    s.x = _player.x;
    s.y = _player.y;
    s.dir = _player.dir.index;
  }

  void _updateCamera() {
    final px = _player.drawX + 8, py = _player.drawY + 8;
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

    final actors = [..._npcs, _player]..sort((a, b) => a.drawY.compareTo(b.drawY));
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
