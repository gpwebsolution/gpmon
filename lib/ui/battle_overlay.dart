/// Tela de batalha: reproduz os eventos do [Battle] com animações
/// (entrada, investidas, efeitos por tipo, captura com arco/estrelas,
/// desmaio, evolução) e oferece o menu de ações.
library;

import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import '../game/audio.dart';
import '../game/battle.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/encounter_transition.dart';
import '../game/haptics.dart';
import '../game/input.dart';
import 'fx/atlas.dart';
import 'fx/creature_sprite.dart';
import 'fx/frame_clock.dart';
import 'fx/fx_layer.dart';
import 'fx/gen1_battle_anim.dart';
import 'fx/gen1_particles.dart';
import 'fx/gen1_wavy_screen.dart';
import 'fx/hud.dart';
import 'fx/red_font.dart';
import 'fx/move_anims.dart';
import 'fx/palette.dart';
import 'fx/palette_image.dart';
import 'fx/move_fx.dart';
import 'fx/timeline.dart';
import 'fx/timings.dart';
import 'battle/battle_layout.dart';
import 'battle/battle_viewport.dart';
import 'battle/status_fx.dart';
import 'battle/trainer_vs.dart';
import 'gb.dart';

part 'battle/battle_animations.dart';
part 'battle/battle_bag.dart';
part 'battle/battle_capture.dart';
part 'battle/battle_dialogue.dart';
part 'battle/battle_effects.dart';
part 'battle/battle_events.dart';
part 'battle/battle_hud.dart';
part 'battle/battle_menu.dart';
part 'battle/battle_scene.dart';
part 'battle/battle_team.dart';

// Estado principal que controla animações e menus da batalha.
class _BattleOverlayState extends State<BattleOverlay> {
  void _setState(VoidCallback fn) => setState(fn);

  bool get _gb => widget.ctrl.colorMode == 'gb';
  Color _c(Color color) => PaletteService.resolveColor(
        _gb ? PaletteMode.gb : PaletteMode.sgb,
        color,
      );
  late final void Function(Btn) _onBtnHandler;

  final _Disp _pe = _Disp(); // inimigo
  final _Disp _pp = _Disp(); // jogador

  /// Layout lógico da arena para o tamanho atual (F31-T3).
  BattleLayout _layout = BattleLayout.standard();
  _Phase _phase = _Phase.busy;
  int _cursor = 0;
  String _pendingItem = 'potion';
  final ValueNotifier<String> _text = ValueNotifier<String>('');
  bool _needSwitch = false;
  bool _optionalSwitch = false;
  BattleResult? _pendingEnd;
  Completer<String>? _forget;
  bool _oldManAutoStarted = false;

  // Núcleo de animação por frames (60 FPS) e camada de efeitos.
  final FrameClock _clock = FrameClock();
  final FxLayerController _fx = FxLayerController();

  /// Notifica apenas a cena animada, evitando reconstruir o overlay inteiro
  /// a cada frame (menu, diálogo e painéis ficam estáveis).
  final ValueNotifier<int> _animFrame = ValueNotifier<int>(0);

  void _markFrame() {
    if (mounted) _animFrame.value++;
  }

  // Transformações dos sprites.
  double _enemyDx = 0, _enemyDy = 0;
  final double _enemyRot = 0;
  double _enemyOpacity = 1, _enemyScale = 1;
  double _enemyFlash = 0;
  double _playerDx = 0, _playerDy = 0;
  final double _playerRot = 0;
  double _playerOpacity = 1, _playerScale = 1;
  double _playerFlash = 0;
  bool _enemyHidden = false, _playerHidden = false;
  double _enemySink = 0, _playerSink = 0;

  // Efeitos especiais de mon fiéis (F51): deslocamento, escala, squish,
  // visibilidade e tremor do HUD inimigo. Persistem entre quadros da animação
  // e são zerados ao fim do golpe.
  double _enemyFxDx = 0, _enemyFxDy = 0;
  double _playerFxDx = 0, _playerFxDy = 0;
  double _enemyFxScale = 1, _playerFxScale = 1;
  double _enemySquishX = 1, _playerSquishX = 1;
  bool _enemyFxHidden = false, _playerFxHidden = false;
  double _enemyHudDx = 0;

  // Setas de atributo (StatFxPainter).
  bool _statActive = false, _statUp = true;
  double _statT = 0;
  Offset _statCenter = Offset.zero;
  Color _statColor = Colors.white;

  // Partículas de status (StatusFxPainter).
  bool _statusFxActive = false;
  double _statusFxT = 0;
  Offset _statusFxCenter = Offset.zero;
  StatusFxProfile _statusFxProfile = statusFxFor(Status.none);

  // Anel de materialização no envio (SpawnFxPainter).
  double _spawnT = 0;
  Offset _spawnCenter = Offset.zero;

  // Evolução: silhuetas alternando entre as duas formas.
  bool _evolving = false, _evolutionCancelled = false;
  String _evolveOld = '';
  String _evolveNew = '';
  int _evolveTick = 0;

  // Esfera.
  bool _ballVisible = false;
  double _ballX = 0, _ballY = 0, _ballRot = 0, _ballScale = 1;
  String _ballBase = 'sphere_poke';
  bool _ballOpen = false;
  int _ballFrame = 0;
  int _ballSwing = 0;

  // Transição de entrada (1 = tela preta, 0 = cena visível).
  double _transition = 1;
  BattleWipeStyle _wipeStyle = BattleWipeStyle.doubleCircle;

  /// Seta piscante isolada: muda sem reconstruir o overlay inteiro.
  final ValueNotifier<bool> _arrowOn = ValueNotifier<bool>(true);
  late final _Blink _blink;

  // Treinador adversário (entra antes de enviar a criatura).
  bool _trainerVisible = false;
  String _trainerSprite = '';
  String _trainerPortrait = '';
  List<Color>? _trainerPalette;
  double _trainerDx = 0, _trainerDy = 0, _trainerOpacity = 1;
  double _trainerReveal = 0;

  // Treinador do jogador (costas) durante o envio.
  bool _ptrainerVisible = false;
  int _ptrainerFrame = 0;

  // Feixe de retorno (0..1) aplicado como tom vermelho + encolhimento.
  double _enemyRecall = 0, _playerRecall = 0;

  // Efeito de golpe/captura.
  bool _fxActive = false;
  Offset _fxCenter = Offset.zero;
  Color _fxColor = Colors.white;
  double _fxT = 0;
  int _fxCount = 8;

  // Animação do golpe (partículas por tipo / JSON declarativo).
  MoveFxSpec? _moveSpec;
  double _moveT = 0;
  Offset _moveFrom = Offset.zero;
  Offset _moveTo = Offset.zero;

  // Animação fiel do Red (tilesets de move_anim_0/1), quando disponível.
  Gen1AnimFrame? _gen1Frame;

  // Partículas de tela fiéis (gotas/pétalas/folhas/bolas).
  Gen1ParticleKind? _particleKind;
  bool _particlePlayer = true;
  double _particleT = 0;

  // Distorção por scanline (`SE_WAVY_SCREEN`) sobre a captura da arena.
  final GlobalKey _captureKey = GlobalKey();
  ui.Image? _wavyImage;
  int _wavyFrame = 0;

  // Registra os botões e inicia a transição de entrada.
  @override
  void initState() {
    super.initState();
    _wipeStyle = _styleFor(b);
    _blink = _Blink(() {
      if (mounted) _arrowOn.value = !_arrowOn.value;
    });
    _clock.addListener(_blink);
    _onBtnHandler = _onBtn;
    widget.ctrl.input.push(_onBtnHandler);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _introTransition();
      if (mounted) _play(b.start());
    });
  }

  // Libera relógio, animações e notificadores ao fechar.
  @override
  void dispose() {
    if (_forget != null && !_forget!.isCompleted) _forget!.complete('');
    widget.ctrl.input.remove(_onBtnHandler);
    _clock.removeListener(_blink);
    _clock.dispose();
    _arrowOn.dispose();
    _animFrame.dispose();
    _text.dispose();
    _fx.dispose();
    _wavyImage?.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ animação base

  // ------------------------------------------------------------ interface
  // Monta a arena, criaturas, efeitos e menus da batalha.
  @override
  Widget build(BuildContext context) {
    BattleOverlay.debugBuilds++;
    final showTeam = _phase == _Phase.team ||
        _phase == _Phase.forced ||
        _phase == _Phase.bagTarget;
    final dmgAnim = widget.ctrl.colorMode == 'gb';
    final padding = MediaQuery.paddingOf(context);
    return BattleViewport(
      background: b.battleBg,
      captureKey: _captureKey,
      builder: (context, layout) {
        _layout = layout;
        final bottom = Positioned(
            left: 0,
            right: 0,
            top: layout.bottomTop,
            bottom: 0,
            child: RepaintBoundary(child: _bottom()));
        final team = showTeam
            ? Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: layout.arenaHeight,
                child: RepaintBoundary(child: _teamPanel()))
            : null;
        // Desenha os efeitos especiais sobre a cena de batalha.
        return FxLayer(
          clock: _clock,
          controller: _fx,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: ListenableBuilder(
                    listenable: _animFrame,
                    builder: (context, _) => Stack(
                      fit: StackFit.expand,
                      children: [
                        _platform(layout, enemy: true),
                        if (!b.isSafari && !b.isOldManTutorial)
                          _platform(layout, enemy: false),
                        // inimigo (sem HUD na demo do Velho)
                        if (!b.isOldManTutorial)
                          Positioned(
                              key: const Key('battle-enemy-info'),
                              left: layout.enemyInfoRect.left + _enemyHudDx,
                              top: layout.enemyInfoRect.top,
                              width: layout.enemyInfoRect.width,
                              child: _infoBox(_pe, player: false)),
                        Positioned(
                          left: layout.enemyCenter.dx -
                              BattleLayout.enemySpriteSize / 2 +
                              _enemyDx +
                              _enemyFxDx,
                          top: layout.enemyCenter.dy -
                              BattleLayout.enemySpriteSize / 2 +
                              _enemyDy +
                              _enemyFxDy,
                          width: BattleLayout.enemySpriteSize,
                          height: BattleLayout.enemySpriteSize,
                          child: _creatureSprite(_pe, enemy: true),
                        ),
                        if (_trainerVisible)
                          Positioned.fill(
                            child: TrainerVsBar(
                              name: b.trainerName,
                              sprite: _trainerSprite,
                              portrait: _trainerPortrait,
                              palette: _trainerPalette,
                              trainerClass: b.trainerClass,
                              reveal: _trainerReveal,
                              dx: _trainerDx,
                              dy: _trainerDy,
                              spriteOpacity: _trainerOpacity,
                            ),
                          ),
                        // jogador (no Safari/demo do Velho não há criatura)
                        if (!b.isSafari && !b.isOldManTutorial)
                          Positioned(
                            left: layout.playerCenter.dx -
                                32 +
                                _playerDx +
                                _playerFxDx,
                            top: layout.playerCenter.dy -
                                32 +
                                _playerDy +
                                _playerFxDy,
                            width: 64,
                            height: 64,
                            child: _creatureSprite(_pp, enemy: false),
                          ),
                        if (b.isOldManTutorial)
                          Positioned(
                            key: const Key('battle-old-man-back'),
                            left: 0,
                            top: layout.playerCenter.dy - 26,
                            width: 56,
                            height: 56,
                            child: const FxSpriteView(
                              name: 'trainer_old_man_back',
                              width: 56,
                              height: 56,
                            ),
                          ),
                        if (_evolving)
                          Positioned(
                            left: layout.playerCenter.dx - 32,
                            top: layout.playerCenter.dy - 32,
                            width: 64,
                            height: 64,
                            child: Transform.scale(
                              scale: _playerScale,
                              child: _evolveSprite(),
                            ),
                          ),
                        if (_ptrainerVisible)
                          Positioned(
                            left: 0,
                            top: layout.playerCenter.dy - 26,
                            width: 56,
                            height: 56,
                            child: FxSpriteView(
                              name: 'trainer_player_back',
                              frame: _ptrainerFrame,
                              width: 56,
                              height: 56,
                            ),
                          ),
                        if (!b.isSafari && !b.isOldManTutorial)
                          Positioned(
                              key: const Key('battle-player-info'),
                              left: layout.playerInfoRect.left,
                              top: layout.playerInfoRect.top,
                              width: layout.playerInfoRect.width,
                              child: _infoBox(_pp, player: true)),
                        // efeitos
                        if (_fxActive)
                          Positioned(
                            left: _fxCenter.dx - 32,
                            top: _fxCenter.dy - 32,
                            width: 64,
                            height: 64,
                            child: IgnorePointer(
                              child: CustomPaint(
                                  painter:
                                      _BurstPainter(_fxT, _fxColor, _fxCount)),
                            ),
                          ),
                        if (_statActive)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: StatFxPainter(
                                  up: _statUp,
                                  t: _statT,
                                  center: _statCenter,
                                  color: _statColor,
                                  gb: dmgAnim,
                                ),
                              ),
                            ),
                          ),
                        if (_statusFxActive)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: StatusFxPainter(
                                  profile: _statusFxProfile,
                                  t: _statusFxT,
                                  center: _statusFxCenter,
                                  gb: dmgAnim,
                                ),
                              ),
                            ),
                          ),
                        if (_enemyRecall > 0.01)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: RecallFxPainter(
                                  t: _enemyRecall,
                                  center: layout.enemyCenter,
                                  gb: dmgAnim,
                                ),
                              ),
                            ),
                          ),
                        if (_playerRecall > 0.01)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: RecallFxPainter(
                                  t: _playerRecall,
                                  center: layout.playerCenter,
                                  gb: dmgAnim,
                                ),
                              ),
                            ),
                          ),
                        if (_spawnT > 0)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: SpawnFxPainter(
                                  t: _spawnT,
                                  center: _spawnCenter,
                                  gb: dmgAnim,
                                ),
                              ),
                            ),
                          ),
                        // animação do golpe (partículas por tipo)
                        if (_moveSpec != null)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: MoveFxPainter(
                                  spec: _moveSpec!,
                                  t: _moveT,
                                  from: _moveFrom,
                                  to: _moveTo,
                                  gb: dmgAnim,
                                ),
                              ),
                            ),
                          ),
                        // animação fiel do Red (tilesets de move_anim_0/1)
                        if (_gen1Frame != null)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: Gen1AnimPainter(
                                  frame: _gen1Frame!,
                                  width: layout.width,
                                  arenaHeight: layout.arenaHeight,
                                  dmg: dmgAnim,
                                ),
                              ),
                            ),
                          ),
                        // partículas de tela fiéis do Red
                        if (_particleKind != null)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: Gen1ParticlePainter(
                                  kind: _particleKind!,
                                  t: _particleT,
                                  playerAttacking: _particlePlayer,
                                  width: layout.width,
                                  arenaHeight: layout.arenaHeight,
                                  image: Gen1BattleAnims.tilesetImage(0,
                                      dmg: dmgAnim),
                                ),
                              ),
                            ),
                          ),
                        // esfera
                        if (_ballVisible)
                          Positioned(
                            left: _ballX - 12,
                            top: _ballY - 12,
                            width: 24,
                            height: 24,
                            child: Transform.rotate(
                              angle: _ballRot,
                              child: Transform.scale(
                                scale: _ballScale,
                                child: FxSpriteView(
                                  name: _ballOpen
                                      ? '${_ballBase}_open'
                                      : (_ballSwing > 0
                                          ? '${_ballBase}_swing_r'
                                          : (_ballSwing < 0
                                              ? '${_ballBase}_swing_l'
                                              : '${_ballBase}_closed')),
                                  frame: _ballFrame,
                                  width: 24,
                                  height: 24,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_wavyImage != null)
                Positioned(
                  left: 0,
                  top: 0,
                  width: layout.width,
                  height: layout.arenaHeight,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: Gen1WavyScreenPainter(
                        image: _wavyImage!,
                        frame: _wavyFrame,
                        width: layout.width,
                        arenaHeight: layout.arenaHeight,
                        scale: layout.scale,
                        padding: padding,
                      ),
                    ),
                  ),
                ),
              bottom,
              if (team != null) team,
              // Cobre a cena com a animação de transição.
              if (_transition > 0)
                Positioned.fill(
                  child: RepaintBoundary(
                    child: IgnorePointer(
                      child: ListenableBuilder(
                        listenable: _animFrame,
                        builder: (context, _) => CustomPaint(
                          painter: _WipePainter(
                            _transition,
                            _wipeStyle,
                            gb: dmgAnim,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
