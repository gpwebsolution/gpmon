/// Mundo aberto renderizado com Flame: mapas em grade 16x16, jogador e NPCs.
library;

import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart';
import 'package:flame/extensions.dart';
import 'package:flame/game.dart';
import 'audio.dart';
import 'controller.dart';
import 'data.dart';
import 'maps.dart';
import '../ui/fx/atlas.dart';
import '../ui/fx/fade.dart';
import '../ui/fx/frame_clock.dart';
import '../ui/fx/timings.dart';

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

/// Água vira onda de costa quando encosta em terra firme.
String waterAnimFor({required bool nearLand}) =>
    nearLand ? 'world_coast' : 'world_water';

/// A luz da torre fica no canto superior esquerdo de cada bloco de telhado.
bool towerLightAt({
  required int tile,
  required int above,
  required int left,
}) =>
    tile == 6 && above != 6 && left != 6;

/// O PC ocupa o início de cada fileira de prateleiras (tile 14).
bool pcAt({required int tile, required int left}) => tile == 14 && left != 14;

/// Alterna a tela do PC (ligado/desligado) a 2 FPS.
bool pcScreenOn(double time) => (time * 2).floor().isOdd;

/// Sequência da máquina de cura: 6 esferas acendem uma a uma, depois pausa.
class WorldHealSequence {
  WorldHealSequence._();

  static const int balls = 6;
  static const int framesPerBall = 8;
  static const int holdFrames = 18;
  static const int totalFrames = balls * framesPerBall + holdFrames;
  static const double totalSeconds = totalFrames / 60.0;

  /// Índice da esfera acesa em [elapsed] segundos (-1 na pausa final).
  static int litBall(double elapsed) {
    if (elapsed < 0 || elapsed >= totalSeconds) return -1;
    final frame = (elapsed * 60).floor();
    if (frame >= balls * framesPerBall) return -1;
    return frame ~/ framesPerBall;
  }
}

class _WorldView extends Component {
  final RpgGame game;
  _WorldView(this.game);
  @override
  void render(Canvas canvas) => game.renderWorld(canvas);
}

class RpgGame extends FlameGame {
  RpgGame(this.ctrl)
      : super(
            camera:
                CameraComponent.withFixedResolution(width: 160, height: 144));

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

  double _time = 0;
  final FrameClock _fxClock = FrameClock();
  FadeTimeline? _fadeTimeline;
  void Function()? _pendingWarp;

  _Actor? _alertNpc;
  NpcDef? _alertTrainer;
  double _alertTimer = 0;
  double _alertStep = 0;

  _Actor? _emoteNpc;
  String _emoteText = '';
  double _emoteTimer = 0;

  bool _encounterActive = false;
  double _encounterT = 0;
  void Function()? _encounterThen;
  static const double encounterSeconds = 0.85;

  bool _partyWasHurt = false;
  bool _healing = false;
  double _healT = 0;
  (int, int)? _healMachine;
  _Actor? _healNurse;
  Dir? _nurseDir;

  bool get _transitioning => _fadeTimeline != null;
  double get _fade => _fadeTimeline?.value ?? 0;

  @override
  Future<void> onLoad() async {
    _tiles = await images.load('tiles.png');
    await FxAtlas.load();
    for (final n in [
      'player',
      'rival',
      'villager',
      'nurse',
      'prof',
      'trainer'
    ]) {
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
    _endHealSequence();
    map = Maps.get(id);
    ctrl.state.mapId = id;
    AudioService.instance.playBgm(map.bgm);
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
    _time += dt;

    _fxClock.tick(dt);
    _updateHealSequence(dt);

    if (_encounterActive) {
      _encounterT += dt;
      if (_encounterT >= encounterSeconds) {
        _encounterActive = false;
        _encounterT = 0;
        final then = _encounterThen;
        _encounterThen = null;
        then?.call();
      }
    }

    if (_alertNpc != null) {
      _alertTimer -= dt;
      final n = _alertNpc!;
      if (n.moving) {
        n.t += dt / stepTime;
        if (n.t >= 1) {
          n.t = 0;
          n.moving = false;
          n.x = n.toX;
          n.y = n.toY;
        }
      } else {
        final dx = _player.x - n.x, dy = _player.y - n.y;
        if (dx.abs() + dy.abs() <= 1 || _alertTimer <= 0) {
          final d = _alertTrainer;
          _alertNpc = null;
          _alertTrainer = null;
          _alertTimer = 0;
          _alertStep = 0;
          if (d != null) ctrl.startTrainer(d);
        } else {
          _alertStep -= dt;
          if (_alertStep <= 0) {
            _alertStep = 0.1;
            _stepToward(n, dx, dy);
          }
        }
      }
    }

    if (_emoteTimer > 0) {
      _emoteTimer -= dt;
      if (_emoteTimer <= 0) {
        _emoteNpc = null;
        _emoteText = '';
      }
    }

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

    final busy = _transitioning || _alertTimer > 0 || _encounterActive;
    if (!_player.moving && !ctrl.modal && !_pendingArrive && !busy) {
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

  void _startFadeIn({Completer<void>? completer}) {
    if (_fadeTimeline != null) {
      if (completer != null && !completer.isCompleted) completer.complete();
      return;
    }
    final fade = FadeTimeline(
      out: false,
      totalFrames: FxTimings.fadeIn,
      onComplete: () {
        _fadeTimeline = null;
        if (completer != null && !completer.isCompleted) completer.complete();
      },
    );
    _fadeTimeline = fade;
    fade.start(_fxClock);
  }

  void _startFadeOut({
    bool autoIn = false,
    void Function()? then,
    Completer<void>? completer,
  }) {
    if (_fadeTimeline != null) {
      if (completer != null && !completer.isCompleted) completer.complete();
      return;
    }
    _pendingWarp = then;
    final fade = FadeTimeline(
      out: true,
      totalFrames: FxTimings.fadeOut,
      onComplete: () {
        final cb = _pendingWarp;
        _pendingWarp = null;
        _fadeTimeline = null;
        cb?.call();
        if (autoIn) {
          _startFadeIn();
        } else if (completer != null && !completer.isCompleted) {
          completer.complete();
        }
      },
    );
    _fadeTimeline = fade;
    fade.start(_fxClock);
  }

  /// Usado pelos scripts (fadeOut/fadeIn) via controller.
  Future<void> scriptFade(bool out) {
    if (ctrl.state.options['battleAnimations'] == false) {
      _fadeTimeline?.cancel();
      _fadeTimeline = null;
      return Future.value();
    }
    final completer = Completer<void>();
    if (out) {
      _startFadeOut(completer: completer);
    } else {
      _startFadeIn(completer: completer);
    }
    return completer.future;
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

    final trigger = map.triggerAt(_player.x, _player.y);
    if (trigger != null &&
        (trigger.onceFlag == null ||
            !ctrl.state.flags.contains(trigger.onceFlag))) {
      if (trigger.onceFlag != null) ctrl.state.flags.add(trigger.onceFlag!);
      ctrl.runScript(trigger.script);
      return;
    }

    for (final n in _npcs) {
      final d = n.def!;
      if (d.role == NpcRole.trainer &&
          !ctrl.state.flags.contains('beat:${d.id}') &&
          _sees(n)) {
        _alertNpc = n;
        _alertTrainer = d;
        _alertTimer = 3.0;
        _alertStep = 0.35;
        AudioService.instance.sfx('sfx_alert');
        return;
      }
    }

    if (map.isTallGrass(_player.x, _player.y) &&
        ctrl.state.team.any((c) => !c.fainted)) {
      final rareId = map.rareEncounterId;
      final rare = rareId == null ? null : Data.encounters[rareId];
      if (rare != null &&
          rare.unlockedBy(ctrl.state.flags, badges: ctrl.state.badgeCount) &&
          rare.slots.isNotEmpty &&
          rare.rate > 0 &&
          _rng.nextInt(256) < rare.rate) {
        ctrl.startWild(map, tableId: rareId);
        return;
      }
      final table = Data.encounters[map.encounterId ?? map.id];
      final rate = table?.rate ?? map.encounterRate;
      final hasPool =
          (table?.slots.isNotEmpty ?? false) || map.wildPool.isNotEmpty;
      if (hasPool && rate > 0 && _rng.nextInt(256) < rate) {
        ctrl.startWild(map);
      }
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

  /// Move o treinador um tile na direção do jogador até ficar adjacente.
  void _stepToward(_Actor n, int dx, int dy) {
    final moves = <(int, int, Dir)>[];
    final sx = dx.sign, sy = dy.sign;
    if (dx.abs() >= dy.abs()) {
      if (sx != 0) moves.add((sx, 0, sx > 0 ? Dir.right : Dir.left));
      if (sy != 0) moves.add((0, sy, sy > 0 ? Dir.down : Dir.up));
    } else {
      if (sy != 0) moves.add((0, sy, sy > 0 ? Dir.down : Dir.up));
      if (sx != 0) moves.add((sx, 0, sx > 0 ? Dir.right : Dir.left));
    }
    for (final (mx, my, dir) in moves) {
      final tx = n.x + mx, ty = n.y + my;
      if (tx == _player.x && ty == _player.y) continue;
      if (!map.inBounds(tx, ty) || map.isSolid(tx, ty)) continue;
      if (_npcs.any((o) => o != n && o.x == tx && o.y == ty)) continue;
      n
        ..dir = dir
        ..toX = tx
        ..toY = ty
        ..moving = true
        ..t = 0;
      return;
    }
  }

  void _warpTo(String id, int x, int y, Dir d) {
    if (_transitioning) return;
    AudioService.instance.sfx('sfx_warp');
    _startFadeOut(
      autoIn: true,
      then: () {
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
      },
    );
  }

  void warpToNamed(String id, int x, int y, String dir) =>
      _warpTo(id, x, y, DirX.fromName(dir));

  /// Usado após derrota para voltar ao Centro de Cura.
  void teleport(String id, int x, int y) => _warpTo(id, x, y, Dir.down);

  /// Transição de encontro selvagem: congela o jogador, toca o jingle e o cry,
  /// pisca a tela e só então chama [then] (início da batalha).
  void startEncounter(String species, void Function() then) {
    if (_encounterActive || _transitioning) {
      then();
      return;
    }
    _encounterActive = true;
    _encounterT = 0;
    _encounterThen = then;
    AudioService.instance.playJingle('jingle_encounter');
    AudioService.instance.cry(species, priority: 96);
  }

  void showEmote(String npcId, String emote) {
    for (final n in _npcs) {
      if (n.def?.id == npcId) {
        _emoteNpc = n;
        _emoteText = emote;
        _emoteTimer = 1.2;
        return;
      }
    }
  }

  void interact() {
    if (!_ready || _player.moving || ctrl.modal) return;
    final tx = _player.x + _player.dir.dx, ty = _player.y + _player.dir.dy;

    final item = map.itemAt(tx, ty);
    if (item != null) {
      if (item.flag == null || !ctrl.state.flags.contains(item.flag)) {
        if (item.flag != null) ctrl.state.flags.add(item.flag!);
        if (item.script != null && item.script!.isNotEmpty) {
          ctrl.runScript(item.script!);
          return;
        }
        ctrl.giveItem(item.itemId, item.count);
        final name = Data.items[item.itemId]?.name ?? item.itemId;
        AudioService.instance.sfx('sfx_buy');
        ctrl.showDialog(['Você achou $name!']);
        return;
      }
    }

    for (final n in _npcs) {
      if (n.x == tx && n.y == ty) {
        n.dir = _player.dir.opposite;
        ctrl.interactNpc(n.def!);
        return;
      }
    }

    final signScript = map.signScripts['$tx,$ty'];
    if (signScript != null) {
      ctrl.runScript(signScript);
      return;
    }
    final sign = map.signs['$tx,$ty'];
    if (sign != null) {
      ctrl.showDialog([sign]);
    }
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

  // -------------------------------------------------- máquina de cura
  void _updateHealSequence(double dt) {
    final team = ctrl.state.team;
    final hurt = team.any((c) => c.hp < c.maxHp);
    if (hurt) _partyWasHurt = true;

    if (_healing) {
      _healT += dt;
      if (_healT >= WorldHealSequence.totalSeconds) _endHealSequence();
      return;
    }
    if (_partyWasHurt && team.isNotEmpty && !hurt && map.id == 'center') {
      _partyWasHurt = false;
      _startHealSequence();
    }
  }

  void _startHealSequence() {
    (int, int)? spot;
    for (var y = 0; y < map.height && spot == null; y++) {
      for (var x = 0; x < map.width; x++) {
        if (map.tileAt(x, y) == 12) {
          spot = (x, y);
          break;
        }
      }
    }
    if (spot == null) return;

    _Actor? nurse;
    for (final n in _npcs) {
      if (n.def?.role == NpcRole.nurse) {
        nurse = n;
        break;
      }
    }
    _healing = true;
    _healT = 0;
    _healMachine = spot;
    _healNurse = nurse;
    _nurseDir = nurse?.dir;
    if (nurse != null) nurse.dir = Dir.up;
    AudioService.instance.playJingle('jingle_heal');
  }

  void _endHealSequence() {
    if (!_healing) return;
    _healing = false;
    _healT = 0;
    _healMachine = null;
    final nurse = _healNurse;
    final dir = _nurseDir;
    if (nurse != null && dir != null) nurse.dir = dir;
    _healNurse = null;
    _nurseDir = null;
  }

  bool _nearLand(int x, int y) {
    for (final (dx, dy) in const [(-1, 0), (1, 0), (0, -1), (0, 1)]) {
      final t = map.tileAt(x + dx, y + dy);
      if (t >= 0 && t != 3) return true;
    }
    return false;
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
        final idx = map.tileAt(x, y);
        if (idx < 0) continue;
        canvas.drawImageRect(
          _tiles,
          Rect.fromLTWH(idx * 16.0, 0, 16, 16),
          Rect.fromLTWH(x * 16.0, y * 16.0, 16, 16),
          _paint,
        );
        if (idx == 3) {
          _drawWorldAnim(
            canvas,
            waterAnimFor(nearLand: _nearLand(x, y)),
            x,
            y,
          );
        } else if (idx == 1) {
          _drawWorldAnim(canvas, 'world_grass', x, y);
        } else if (idx == 10) {
          _drawWorldAnim(canvas, 'world_flower', x, y);
        } else if (idx == 4) {
          _drawWorldAnim(canvas, 'world_tree', x, y);
        } else if (idx == 7) {
          _drawWorldAnim(canvas, 'world_door', x, y);
        } else if (towerLightAt(
          tile: idx,
          above: map.tileAt(x, y - 1),
          left: map.tileAt(x - 1, y),
        )) {
          _drawWorldAnim(canvas, 'world_tower', x, y);
        } else if (pcAt(tile: idx, left: map.tileAt(x - 1, y))) {
          _drawWorldAnim(canvas, 'world_pc', x, y,
              frame: pcScreenOn(_time) ? 1 : 0);
        } else if (idx == 12) {
          _drawWorldAnim(canvas, 'world_heal_machine', x, y);
        }
      }
    }

    final actors = [..._npcs, _player]
      ..sort((a, b) => a.drawY.compareTo(b.drawY));
    for (final a in actors) {
      final anim = FxAtlas.maybe('world_${a.sprite}');
      final animImg = anim == null ? null : FxAtlas.decodedImage(anim.image);
      if (anim != null && animImg != null) {
        final frame =
            a.dir.index * 3 + (a.moving ? 1 + ((_time * 8).floor() % 2) : 0);
        canvas.drawImageRect(
          animImg,
          anim.frameRect(frame),
          Rect.fromLTWH(a.drawX, a.drawY, 16, 16),
          _paint,
        );
        continue;
      }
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

    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final idx = map.aboveAt(x, y);
        if (idx < 0) continue;
        canvas.drawImageRect(
          _tiles,
          Rect.fromLTWH(idx * 16.0, 0, 16, 16),
          Rect.fromLTWH(x * 16.0, y * 16.0, 16, 16),
          _paint,
        );
      }
    }

    if (_alertNpc != null) _drawAlert(canvas, _alertNpc!, '!');
    if (_emoteNpc != null) _drawAlert(canvas, _emoteNpc!, _emoteText);
    if (_healing) _drawHealSequence(canvas);
    if (_encounterActive) _drawEncounterFlash(canvas, cam);

    if (_fade > 0) {
      final overlay = Paint()
        ..color =
            const Color(0xFF071120).withValues(alpha: _fade.clamp(0.0, 1.0))
        ..isAntiAlias = false;
      canvas.drawRect(Rect.fromLTWH(cam.x - 80, cam.y - 72, 160, 144), overlay);
    }
  }

  void _drawEncounterFlash(Canvas canvas, Vector2 cam) {
    final t = _encounterT;
    final Color color;
    if (t < 0.10) {
      color = const Color(0xFFF8F8D8);
    } else if (t < 0.18) {
      color = const Color(0xFF071120);
    } else if (t < 0.26) {
      color = const Color(0xFFF8F8D8);
    } else {
      color = const Color(0xFF071120);
    }
    final p = Paint()
      ..color = color
      ..isAntiAlias = false;
    canvas.drawRect(Rect.fromLTWH(cam.x - 80, cam.y - 72, 160, 144), p);
  }

  void _drawWorldAnim(Canvas canvas, String key, int x, int y, {int? frame}) {
    final s = FxAtlas.maybe(key);
    final img = s == null ? null : FxAtlas.decodedImage(s.image);
    if (s == null || img == null) return;
    final f = s.frames <= 1 ? 0 : (frame ?? (_time * s.fps).floor()) % s.frames;
    canvas.drawImageRect(
      img,
      s.frameRect(f),
      Rect.fromLTWH(x * 16.0, y * 16.0, 16, 16),
      _paint,
    );
  }

  void _drawHealSequence(Canvas canvas) {
    final machine = _healMachine;
    if (machine == null) return;
    final (mx, my) = machine;
    final lit = WorldHealSequence.litBall(_healT);
    final p = Paint()..isAntiAlias = false;
    final baseX = mx * 16.0 + 1;
    final baseY = my * 16.0 + 6;
    for (var i = 0; i < WorldHealSequence.balls; i++) {
      final x = baseX + i * 5;
      final on = i == lit;
      p.color = const Color(0xFF1B241A);
      canvas.drawRect(Rect.fromLTWH(x - 1, baseY - 1, 7, 7), p);
      p.color = on ? const Color(0xFFF8D038) : const Color(0xFFB03030);
      canvas.drawRect(Rect.fromLTWH(x, baseY, 5, 3), p);
      p.color = on ? const Color(0xFFFFFFFF) : const Color(0xFFD8D8D8);
      canvas.drawRect(Rect.fromLTWH(x, baseY + 3, 5, 2), p);
      p.color = const Color(0xFF1B241A);
      canvas.drawRect(Rect.fromLTWH(x, baseY + 2, 5, 1), p);
      if (on) {
        p.color = const Color(0xFFFFFFFF);
        canvas.drawRect(Rect.fromLTWH(x + 2, baseY - 3, 1, 2), p);
        canvas.drawRect(Rect.fromLTWH(x + 1, baseY - 2, 3, 1), p);
      }
    }

    final nurse = _healNurse;
    if (nurse != null) {
      final bob = sin(_healT * 10).abs() * 2;
      _drawHeart(canvas, nurse.drawX + 6, nurse.drawY - 10 - bob, p);
    }
  }

  void _drawHeart(Canvas canvas, double x, double y, Paint p) {
    p.color = const Color(0xFFE84858);
    canvas.drawRect(Rect.fromLTWH(x, y, 5, 4), p);
    canvas.drawRect(Rect.fromLTWH(x - 1, y + 1, 7, 2), p);
    canvas.drawRect(Rect.fromLTWH(x + 1, y + 4, 3, 1), p);
    p.color = const Color(0xFFFFB0B8);
    canvas.drawRect(Rect.fromLTWH(x + 1, y + 1, 1, 1), p);
  }

  void _drawAlert(Canvas canvas, _Actor n, String text) {
    final bounce = sin(_time * 14).abs() * 1.5;
    final left = n.drawX + 4;
    final top = n.drawY - 12 - bounce;
    final p = Paint()..isAntiAlias = false;
    p.color = const Color(0xFFFFFFFF);
    canvas.drawRect(Rect.fromLTWH(left, top, 9, 10), p);
    p.color = const Color(0xFF1B241A);
    canvas.drawRect(Rect.fromLTWH(left, top, 9, 1), p);
    canvas.drawRect(Rect.fromLTWH(left, top + 9, 9, 1), p);
    canvas.drawRect(Rect.fromLTWH(left, top, 1, 10), p);
    canvas.drawRect(Rect.fromLTWH(left + 8, top, 1, 10), p);
    canvas.drawRect(Rect.fromLTWH(left + 4, top + 2, 1.5, 4), p);
    canvas.drawRect(Rect.fromLTWH(left + 4, top + 7, 1.5, 1.5), p);
  }
}
