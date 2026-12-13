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
import 'encounter_transition.dart';
import 'field_moves.dart';
import 'haptics.dart';
import 'item_icons.dart';
import 'maps.dart';
import 'models.dart';
import 'options.dart';
import 'script/scripts.dart';
import 'world/day_cycle.dart';
import 'world/encounters.dart';
import 'world/render_cache.dart';
import 'world/weather.dart';
import '../ui/fx/atlas.dart';
import '../ui/fx/fade.dart';
import '../ui/fx/frame_clock.dart';
import '../ui/fx/timings.dart';

/// Frame de uma animação ambiente; a fase depende do tile para não sincronizar.
int worldAnimFrame({
  required int frames,
  required int fps,
  required double time,
  required int x,
  required int y,
}) {
  if (frames <= 1) return 0;
  final phase = (x * 7 + y * 13) % frames;
  return ((time * fps).floor() + phase) % frames;
}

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

/// Tile dedicado de escada entre andares (índice 16 em tiles.png).
const int stairsTile = 16;

bool stairsAt({required int tile}) => tile == stairsTile;

/// Flag que libera andar sobre a água (Surf).
const String surfFlag = 'surf';

bool canWalkOnWater(Set<String> flags) => flags.contains(surfFlag);

/// Áreas que disparam encontros: grama alta, água com Surf e cavernas.
bool encounterTile({
  required bool tallGrass,
  required bool water,
  required bool cave,
  required Set<String> flags,
}) =>
    tallGrass || cave || (water && canWalkOnWater(flags));

/// Alterna a tela do PC (ligado/desligado) a 2 FPS.
bool pcScreenOn(double time) => (time * 2).floor().isOdd;

/// Item no chão continua visível enquanto a flag de coleta não existe.
bool floorItemVisible(MapItemDef item, Set<String> flags) =>
    !item.hidden && (item.flag == null || !flags.contains(item.flag));

/// Pequena flutuação do item no chão (-1..1 px).
double floorItemBob(double time, int x, int y) =>
    sin(time * 4 + (x + y) * 0.7).roundToDouble();

/// 0/1 = placa solta; 2/3 = placa pressionada (pisca).
int plateFrame({required bool pressed, required double time}) =>
    pressed ? 2 + ((time * 6).floor() % 2) : (time * 3).floor() % 2;

/// Frame da porta: 0 fechada, 1 entreaberta, 2 aberta.
///
/// Fora de um warp fica sempre fechada (sem relógio global). A abertura
/// acompanha o avanço do jogador para o tile da porta em [progress]
/// (`_player.t`), então não há animação ambiente.
int doorFrame({required bool entering, required double progress}) {
  if (!entering) return 0;
  if (progress >= 2 / 3) return 2;
  if (progress >= 1 / 3) return 1;
  return 0;
}

/// Frame de personagem: idle (0) ou passo A/B (1/2) dentro do bloco da
/// direção (`dirIndex * 3`). Depende do progresso no tile, nunca do relógio
/// global, para o passo ficar sincronizado com o deslocamento.
int worldCharFrame({
  required int dirIndex,
  required bool moving,
  required double progress,
}) {
  final base = dirIndex * 3;
  if (!moving) return base;
  return base + 1 + ((progress * 2).floor() % 2);
}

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
  RpgGame(this.ctrl) : super(camera: CameraComponent());

  static const double stepTime = 0.2;

  /// Bicicleta montada dobra a velocidade fora da água.
  double get _playerStepTime =>
      FieldMoves.canRideBike(ctrl.state) && !map.isWater(_player.x, _player.y)
          ? stepTime / 2
          : stepTime;

  final GameController ctrl;
  final Random _rng = Random();
  final Paint _paint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;
  final Paint _shadowPaint = Paint()
    ..color = const Color(0x50000000)
    ..isAntiAlias = false;
  final Paint _overlayPaint = Paint()..isAntiAlias = false;
  final Paint _flashPaint = Paint()..isAntiAlias = false;
  final Paint _tintPaint = Paint()..isAntiAlias = false;
  final Paint _uiPaint = Paint()..isAntiAlias = false;
  final List<_Actor> _actorBuffer = [];

  late Image _tiles;
  final Map<String, Image> _tilesets = {};
  final Map<String, Image> _sprites = {};
  final Map<String, Image> _itemIcons = {};
  late MapDef map;
  late MapRenderCache _render;
  late _Actor _player;
  List<_Actor> _npcs = [];
  static int _compareActorDepth(_Actor a, _Actor b) {
    final byY = a.drawY.compareTo(b.drawY);
    if (byY != 0) return byY;
    final byX = a.drawX.compareTo(b.drawX);
    if (byX != 0) return byX;
    return a.sprite.compareTo(b.sprite);
  }

  bool _ready = false;
  bool _pendingArrive = false;
  int _prevX = 0, _prevY = 0;
  Dir? _bumpDir;
  Vector2 _viewSize = Vector2(160, 144);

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
  EncounterTransition _encounterTransition =
      EncounterTransition.of(EncounterKind.wild);

  bool _partyWasHurt = false;
  bool _healing = false;
  double _healT = 0;
  (int, int)? _healMachine;
  _Actor? _healNurse;
  Dir? _nurseDir;

  bool get _transitioning => _fadeTimeline != null;
  double get _fade => _fadeTimeline?.value ?? 0;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.x <= 0 || size.y <= 0) return;
    final wide = ctrl.screenMode == screenModeWide;
    if (!wide) {
      // Janela lógica fixa 160x144 (10x9 tiles), centralizada pelo widget.
      camera.viewfinder.visibleGameSize =
          Vector2(screenLogicalWidth, screenLogicalHeight);
      _viewSize = Vector2(screenLogicalWidth, screenLogicalHeight);
    } else {
      // Modo AMPLA: revela mais cenário sem tarjas.
      final portrait = size.x / size.y < 160 / 144;
      camera.viewfinder.visibleGameSize =
          portrait ? Vector2(160, 0) : Vector2(0, 144);
      _viewSize = portrait
          ? Vector2(160, 160 * size.y / size.x)
          : Vector2(144 * size.x / size.y, 144);
    }
    if (_ready) _updateCamera();
  }

  /// Reaplica a política de viewport após trocar a opção TELA.
  void refreshViewport() {
    if (!hasLayout) return;
    onGameResize(size);
  }

  Rect get _viewRect {
    final cam = camera.viewfinder.position;
    return Rect.fromCenter(
      center: Offset(cam.x, cam.y),
      width: _viewSize.x,
      height: _viewSize.y,
    );
  }

  @override
  Future<void> onLoad() async {
    final tileImages = {for (final m in Maps.all.values) m.tilesetImage};
    for (final image in tileImages) {
      _tilesets[image] = image == 'tiles.png'
          ? await images.load('tiles.png')
          : await images.load('tilesets/$image');
    }
    _tiles = _tilesets['tiles.png'] ?? await images.load('tiles.png');
    await FxAtlas.load();
    for (final n in [
      'player',
      'player_f',
      'rival',
      'villager',
      'nurse',
      'prof',
      'trainer'
    ]) {
      _sprites[n] = await images.load('chars/$n.png');
    }
    final availableIcons = await ItemIcons.available();
    for (final item in Data.items.values) {
      // Ids do Red sem arte própria caem no ícone genérico.
      _itemIcons[item.id] =
          await images.load(ItemIcons.resolve(availableIcons, item.iconFile));
    }
    camera.viewfinder.anchor = Anchor.center;
    final s = ctrl.state;
    _loadMap(s.mapId);
    var px = s.x, py = s.y;
    if (!map.inBounds(px, py) || map.isSolid(px, py)) {
      px = 1;
      py = 1;
    }
    _player = _Actor(
        px, py, Dir.values[s.dir.clamp(0, 3)], playerSpriteFor(s.gender));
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
    _tiles = _tilesets[map.tilesetImage] ?? _tiles;
    _render = MapRenderCache.build(map);
    ctrl.state.mapId = id;
    AudioService.instance.playMap(id);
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
    ctrl.tickPlayTime(dt);

    _fxClock.tick(dt);
    _updateHealSequence(dt);

    if (_encounterActive) {
      _encounterT += dt;
      if (_encounterT >= _encounterTransition.seconds) {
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
      _player.t += dt / _playerStepTime;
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
          _bumpDir = null;
        } else if (_bumpDir != d) {
          // Bateu na parede/NPC: um toque por direção, sem vibrar sem parar.
          _bumpDir = d;
          unawaited(Haptics.light());
        }
      } else {
        _bumpDir = null;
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
    if (!map.inBounds(x, y)) return false;
    if (map.isSolid(x, y) &&
        !(map.isWater(x, y) && FieldMoves.canSurf(ctrl.state))) {
      return false;
    }
    for (final n in _npcs) {
      if (n.x == x && n.y == y) return false;
    }
    return true;
  }

  void _arrived() {
    ctrl.state.tickRepel();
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

    final method = encounterMethodFor(
      tallGrass: map.isTallGrass(_player.x, _player.y),
      water: map.isWater(_player.x, _player.y),
      surfUnlocked: FieldMoves.canSurf(ctrl.state),
      cave: map.battleBg == 'cave' &&
          (map.caveEncounterId != null || map.encounterId != null),
    );
    if (method != null && ctrl.state.team.any((c) => !c.fainted)) {
      final phase = dayPhaseForSeconds(ctrl.state.playTimeSeconds);
      final weather = weatherForMap(
        map.id,
        battleBg: map.battleBg,
        properties: map.properties,
      );
      final rareId = map.rareEncounterId;
      final rare = rareId == null ? null : Data.encounters[rareId];
      final canBeRare =
          method == EncounterMethod.grass || method == EncounterMethod.cave;
      if (canBeRare &&
          rare != null &&
          rare.unlockedBy(ctrl.state.flags, badges: ctrl.state.badgeCount) &&
          rare.slots.isNotEmpty &&
          rare.rate > 0 &&
          _rng.nextInt(256) <
              encounterRateFor(rare.rate, phase: phase, weather: weather)) {
        ctrl.startWild(map, tableId: rareId);
        return;
      }
      final tableId = encounterTableIdFor(map, method);
      final table = Data.encounters[tableId ?? map.encounterId ?? map.id];
      final baseRate = table?.rate ?? map.encounterRate;
      final rate = encounterRateFor(baseRate, phase: phase, weather: weather);
      final hasPool =
          (table?.slots.isNotEmpty ?? false) || map.wildPool.isNotEmpty;
      if (hasPool && rate > 0 && _rng.nextInt(256) < rate) {
        ctrl.startWild(map, method: method);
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
        ctrl.onMapEntered(id);
      },
    );
  }

  void warpToNamed(String id, int x, int y, String dir) =>
      _warpTo(id, x, y, DirX.fromName(dir));

  /// Usado após derrota para voltar ao Centro de Cura.
  void teleport(String id, int x, int y) => _warpTo(id, x, y, Dir.down);

  /// Transição de encontro: congela o jogador, toca o jingle/aviso e o cry,
  /// pisca a tela na paleta do [kind] e só então chama [then] (início da
  /// batalha).
  void startEncounter(
    String species,
    void Function() then, {
    EncounterKind kind = EncounterKind.wild,
  }) {
    if (_encounterActive || _transitioning) {
      then();
      return;
    }
    final transition = EncounterTransition.of(kind);
    _encounterActive = true;
    _encounterT = 0;
    _encounterThen = then;
    _encounterTransition = transition;
    AudioService.instance.playJingle(transition.jingle);
    if (transition.trainerAlert) {
      AudioService.instance.sfx('sfx_alert', priority: 70);
    }
    if (species.isNotEmpty) {
      AudioService.instance.cry(species, priority: 96);
    }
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
        final itemDef = Data.items[item.itemId];
        final name = itemDef?.name ?? item.itemId;
        AudioService.instance.sfx('sfx_buy');
        ctrl.showDialog(['Você achou $name!'], iconAsset: itemDef?.iconAsset);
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

    if (map.isWater(tx, ty) && FieldMoves.canFish(ctrl.state)) {
      ctrl.startFishing(map);
      return;
    }

    final signScript = map.signScripts['$tx,$ty'];
    if (signScript != null) {
      ctrl.runScript(signScript);
      return;
    }
    final signTextId = map.signTextIds['$tx,$ty'];
    final boundScript = Scripts.scriptForTextId(signTextId);
    if (boundScript != null) {
      ctrl.runScript(boundScript);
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
    final view = _viewRect;
    final halfW = view.width > 0 ? view.width / 2 : 80.0;
    final halfH = view.height > 0 ? view.height / 2 : 72.0;
    final cx =
        mw <= halfW * 2 ? mw / 2 : px.clamp(halfW, mw - halfW).toDouble();
    final cy =
        mh <= halfH * 2 ? mh / 2 : py.clamp(halfH, mh - halfH).toDouble();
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

  // ------------------------------------------------------------ desenho
  void renderWorld(Canvas canvas) {
    if (!_ready) return;
    final view = _viewRect;
    final x0 = max(0, (view.left / 16).floor());
    final x1 = min(map.width - 1, (view.right / 16).ceil());
    final y0 = max(0, (view.top / 16).floor());
    final y1 = min(map.height - 1, (view.bottom / 16).ceil());

    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final idx = map.tileAt(x, y);
        if (idx < 0) continue;
        canvas.drawImageRect(
          _tiles,
          _render.source(idx),
          _render.destination(x, y),
          _paint,
        );
        if (idx == 3) {
          _drawWorldAnim(
            canvas,
            waterAnimFor(nearLand: _render.isCoast(x, y)),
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
          final entering =
              _player.moving && _player.toX == x && _player.toY == y;
          _drawWorldAnim(canvas, 'world_door', x, y,
              frame: doorFrame(entering: entering, progress: _player.t));
        } else if (stairsAt(tile: idx)) {
          _drawWorldAnim(canvas, 'world_stairs', x, y);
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

    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final idx = map.shadowAt(x, y);
        if (idx < 0) continue;
        canvas.drawImageRect(
          _tiles,
          _render.source(idx),
          _render.destination(x, y),
          _paint,
        );
      }
    }

    _drawMapObjects(canvas, x0, x1, y0, y1);

    _actorBuffer
      ..clear()
      ..addAll(_npcs)
      ..add(_player)
      ..sort(_compareActorDepth);
    for (final a in _actorBuffer) {
      final surfing = a.sprite.startsWith('player') &&
          map.isWater(a.x, a.y) &&
          canWalkOnWater(ctrl.state.flags);
      if (surfing) {
        final surf = FxAtlas.maybe('world_${a.sprite}_special');
        final surfImg = surf == null ? null : FxAtlas.decodedImage(surf.image);
        if (surf != null && surfImg != null) {
          canvas.drawImageRect(
            surfImg,
            surf.frameRect(1),
            Rect.fromLTWH(a.drawX, a.drawY, 16, 16),
            _paint,
          );
          continue;
        }
      }
      final anim = FxAtlas.maybe('world_${a.sprite}');
      final animImg = anim == null ? null : FxAtlas.decodedImage(anim.image);
      if (anim != null && animImg != null) {
        final frame = worldCharFrame(
          dirIndex: a.dir.index,
          moving: a.moving,
          progress: a.t,
        );
        canvas.drawImageRect(
          animImg,
          anim.frameRect(frame),
          Rect.fromLTWH(a.drawX, a.drawY, 16, 16),
          _paint,
        );
        continue;
      }
      final img = _sprites[a.sprite];
      if (img == null) {
        // Encontros estáticos (Voltorb/Electrode e as aves/Mewtwo) usam o
        // sprite genérico `static`; desenha a Poké Bola ou um aldeão até a
        // arte própria da Fase 3 para não ficarem invisíveis no mapa.
        if (a.sprite == 'static') {
          if (a.def?.properties['originalSprite'] == 'SPRITE_POKE_BALL') {
            final ball = _itemIcons['poke_ball'] ?? _itemIcons['ball'];
            if (ball != null) {
              canvas.drawImageRect(
                ball,
                Rect.fromLTWH(
                    0, 0, ball.width.toDouble(), ball.height.toDouble()),
                Rect.fromLTWH(a.drawX, a.drawY, 16, 16),
                _paint,
              );
              continue;
            }
          }
          final fallback = _sprites['villager'];
          if (fallback != null) {
            final frame = a.dir.index * 2 + (a.moving && a.t < 0.5 ? 1 : 0);
            canvas.drawImageRect(
              fallback,
              Rect.fromLTWH(frame * 16.0, 0, 16, 16),
              Rect.fromLTWH(a.drawX, a.drawY, 16, 16),
              _paint,
            );
            continue;
          }
        }
        continue;
      }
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
          _render.source(idx),
          _render.destination(x, y),
          _paint,
        );
      }
    }

    final screen = view;
    if (_render.weather != WeatherKind.none) {
      drawWeather(canvas, screen, _render.weather, _time);
    }

    if (_alertNpc != null) _drawAlert(canvas, _alertNpc!, '!');
    if (_emoteNpc != null) _drawAlert(canvas, _emoteNpc!, _emoteText);
    if (_healing) _drawHealSequence(canvas);

    final phase = dayPhaseForSeconds(ctrl.state.playTimeSeconds);
    final tint = dayTint(phase);
    if (tint.a > 0.01) {
      _tintPaint.color = tint;
      canvas.drawRect(screen, _tintPaint);
    }

    if (_encounterActive) _drawEncounterFlash(canvas, view);

    if (_fade > 0) {
      _overlayPaint.color =
          const Color(0xFF071120).withValues(alpha: _fade.clamp(0.0, 1.0));
      canvas.drawRect(screen, _overlayPaint);
    }
  }

  void _drawMapObjects(Canvas canvas, int x0, int x1, int y0, int y1) {
    for (final trigger in _render.plateTriggers) {
      final pressed = trigger.contains(_player.x, _player.y);
      final frame = plateFrame(pressed: pressed, time: _time);
      for (var y = trigger.y; y < trigger.y + trigger.height; y++) {
        for (var x = trigger.x; x < trigger.x + trigger.width; x++) {
          if (x < x0 || x > x1 || y < y0 || y > y1) continue;
          _drawWorldAnim(canvas, 'world_plate', x, y, frame: frame);
        }
      }
    }

    for (final (x, y) in _render.signTiles) {
      if (x < x0 || x > x1 || y < y0 || y > y1) continue;
      _drawWorldAnim(canvas, 'world_sign', x, y);
    }

    for (final item in map.items) {
      if (!floorItemVisible(item, ctrl.state.flags)) continue;
      if (item.x < x0 || item.x > x1 || item.y < y0 || item.y > y1) continue;
      final img = _itemIcons[item.itemId];
      if (img == null) continue;
      final bob = floorItemBob(_time, item.x, item.y);
      final left = item.x * 16.0;
      final top = item.y * 16.0;
      canvas.drawOval(Rect.fromLTWH(left + 4, top + 12, 8, 3), _shadowPaint);
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Rect.fromLTWH(left, top + bob, 16, 16),
        _paint,
      );
    }
  }

  void _drawEncounterFlash(Canvas canvas, Rect view) {
    _flashPaint.color = _encounterTransition.flashColor(_encounterT);
    canvas.drawRect(view, _flashPaint);
  }

  void _drawWorldAnim(Canvas canvas, String key, int x, int y, {int? frame}) {
    final s = FxAtlas.maybe(key);
    final img = s == null ? null : FxAtlas.decodedImage(s.image);
    if (s == null || img == null) return;
    final f = frame ??
        worldAnimFrame(
          frames: s.frames,
          fps: s.fps,
          time: _time,
          x: x,
          y: y,
        );
    canvas.drawImageRect(
      img,
      s.frameRect(f),
      _render.destination(x, y),
      _paint,
    );
  }

  void _drawHealSequence(Canvas canvas) {
    final machine = _healMachine;
    if (machine == null) return;
    final (mx, my) = machine;
    final lit = WorldHealSequence.litBall(_healT);
    final p = _uiPaint;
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
    final p = _uiPaint;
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
