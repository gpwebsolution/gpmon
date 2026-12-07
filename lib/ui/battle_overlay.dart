/// Tela de batalha: reproduz os eventos do [Battle] com animações
/// (entrada, investidas, efeitos por tipo, captura com arco/estrelas,
/// desmaio, evolução) e oferece o menu de ações.
library;

import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/battle.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/input.dart';
import 'fx/atlas.dart';
import 'fx/creature_sprite.dart';
import 'fx/frame_clock.dart';
import 'fx/fx_layer.dart';
import 'fx/hud.dart';
import 'fx/move_anims.dart';
import 'fx/move_fx.dart';
import 'fx/timeline.dart';
import 'fx/timings.dart';
import 'battle/battle_climate.dart';
import 'battle/battle_viewport.dart';
import 'battle/status_fx.dart';
import 'battle/trainer_vs.dart';
import 'gb.dart';

enum _Phase { busy, main, moves, bag, team, forced, bagTarget, forget }

/// Entrada do menu MOCHILA da batalha (medicina, esfera ou voltar).
class _BagEntry {
  final String label;
  final String desc;
  final String? iconAsset;
  final String? medicineId;
  final String? ballId;
  final bool back;
  const _BagEntry({
    required this.label,
    required this.desc,
    this.iconAsset,
    this.medicineId,
    this.ballId,
    this.back = false,
  });
}

class _Disp {
  String name = '';
  int level = 1;
  double hp = 0;
  int maxHp = 1;
  String species = '';
  bool shiny = false;
  bool visible = false;
  int xp = 0;
  Status status = Status.none;
}

/// Estrelas/faíscas em pixel art para efeitos de golpe e captura.
class _BurstPainter extends CustomPainter {
  final double t;
  final Color color;
  final int count;
  _BurstPainter(this.t, this.color, this.count);

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final c = Offset(size.width / 2, size.height / 2);
    final p = Paint()..isAntiAlias = false;
    for (var i = 0; i < count; i++) {
      final a = i / count * 2 * pi + 0.4;
      final r = 3 + 24 * t;
      final s = (1 - t) * 3 + 1;
      p.color = color.withValues(alpha: (1 - t).clamp(0.0, 1.0));
      final o = c + Offset(cos(a) * r, sin(a) * r);
      canvas.drawRect(Rect.fromCenter(center: o, width: s, height: s), p);
    }
    p.color = color.withValues(alpha: ((1 - t) * 0.55).clamp(0.0, 1.0));
    canvas.drawCircle(c, 6 * (1 - t) + 1, p);
  }

  @override
  bool shouldRepaint(covariant _BurstPainter old) =>
      old.t != t || old.color != color || old.count != count;
}

/// Estilo da varredura de entrada, escolhido pelo contexto da batalha.
///
/// As variantes `*Strong` são usadas quando a criatura inimiga é mais forte
/// que a líder do jogador: a varredura fica mais longa e com mais faixas.
enum BattleWipeStyle { wild, wildStrong, trainer, trainerStrong, rival, leader }

extension BattleWipeStyleX on BattleWipeStyle {
  bool get strong =>
      this == BattleWipeStyle.wildStrong ||
      this == BattleWipeStyle.trainerStrong;
}

/// Escolhe o estilo de transição a partir do contexto e da força do inimigo.
BattleWipeStyle wipeStyleFor({
  required bool isTrainer,
  required String trainerSprite,
  required bool enemyStronger,
}) {
  if (!isTrainer) {
    return enemyStronger ? BattleWipeStyle.wildStrong : BattleWipeStyle.wild;
  }
  final sprite = trainerSprite.toLowerCase();
  if (sprite.contains('leader')) return BattleWipeStyle.leader;
  if (sprite.contains('rival')) return BattleWipeStyle.rival;
  return enemyStronger
      ? BattleWipeStyle.trainerStrong
      : BattleWipeStyle.trainer;
}

/// Varredura de entrada/saída por contexto: faixas, colunas, diagonais ou íris.
class _WipePainter extends CustomPainter {
  final double t; // 0 = cena visível, 1 = tela preta
  final BattleWipeStyle style;
  _WipePainter(this.t, [this.style = BattleWipeStyle.wild]);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black;
    if (t <= 0) return;
    switch (style) {
      case BattleWipeStyle.wild:
        _strips(canvas, size, paint, vertical: false);
      case BattleWipeStyle.wildStrong:
        _strips(canvas, size, paint, vertical: false, strong: true);
      case BattleWipeStyle.trainer:
        _strips(canvas, size, paint, vertical: true);
      case BattleWipeStyle.trainerStrong:
        _strips(canvas, size, paint, vertical: true, strong: true);
      case BattleWipeStyle.rival:
        _diagonal(canvas, size, paint);
      case BattleWipeStyle.leader:
        _iris(canvas, size, paint);
    }
    if (t >= 1) canvas.drawRect(Offset.zero & size, paint);
  }

  void _strips(Canvas canvas, Size size, Paint paint,
      {required bool vertical, bool strong = false}) {
    final count = strong ? 12 : 8;
    final step = strong ? 0.04 : 0.06;
    final span = (vertical ? size.width : size.height) / count;
    for (var i = 0; i < count; i++) {
      final local = ((t - i * step) / (strong ? 0.7 : 0.6)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      if (vertical) {
        canvas.drawRect(
          Rect.fromLTWH(i * span, 0, span, size.height * local),
          paint,
        );
      } else {
        canvas.drawRect(
          Rect.fromLTWH(0, i * span, size.width * local, span),
          paint,
        );
      }
    }
    if (strong) {
      // Segunda passada desencontrada deixa a varredura mais intensa.
      for (var i = 0; i < count; i += 2) {
        final local = ((t - i * step - 0.12) / 0.7).clamp(0.0, 1.0);
        if (local <= 0) continue;
        if (vertical) {
          canvas.drawRect(
            Rect.fromLTWH(
                i * span + span / 2, 0, span / 2, size.height * local),
            paint,
          );
        } else {
          canvas.drawRect(
            Rect.fromLTWH(0, i * span + span / 2, size.width * local, span / 2),
            paint,
          );
        }
      }
    }
  }

  void _diagonal(Canvas canvas, Size size, Paint paint) {
    const count = 7;
    final ext = size.width + size.height;
    final band = ext / count;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(0.55);
    for (var i = 0; i < count; i++) {
      final local = ((t - i * 0.05) / 0.65).clamp(0.0, 1.0);
      if (local <= 0) continue;
      canvas.drawRect(
        Rect.fromLTWH(-ext, -ext / 2 + i * band, ext * 2, band * local),
        paint,
      );
    }
    canvas.restore();
  }

  void _iris(Canvas canvas, Size size, Paint paint) {
    final maxR = sqrt(size.width * size.width + size.height * size.height) / 2;
    final r = maxR * t.clamp(0.0, 1.0);
    if (r <= 0) return;
    canvas.drawCircle(size.center(Offset.zero), r, paint);
  }

  @override
  bool shouldRepaint(covariant _WipePainter old) =>
      old.t != t || old.style != style;
}

class BattleOverlay extends StatefulWidget {
  final GameController ctrl;
  final Battle battle;
  const BattleOverlay({super.key, required this.ctrl, required this.battle});

  @override
  State<BattleOverlay> createState() => _BattleOverlayState();
}

class _BattleOverlayState extends State<BattleOverlay> {
  final _Disp _pe = _Disp(); // inimigo
  final _Disp _pp = _Disp(); // jogador
  _Phase _phase = _Phase.busy;
  int _cursor = 0;
  String _pendingItem = 'potion';
  String _text = '';
  bool _needSwitch = false;
  BattleResult? _pendingEnd;
  Completer<String>? _forget;

  // Núcleo de animação por frames (60 FPS) e camada de efeitos.
  final FrameClock _clock = FrameClock();
  final FxLayerController _fx = FxLayerController();

  bool get _animations =>
      widget.ctrl.state.options['battleAnimations'] != false;

  // Transformações dos sprites.
  double _enemyDx = 0, _enemyDy = 0;
  final double _enemyRot = 0;
  double _enemyOpacity = 1, _enemyScale = 1;
  double _enemyFlash = 0;
  double _playerDx = 0, _playerDy = 0;
  final double _playerRot = 0;
  double _playerOpacity = 1, _playerScale = 1;
  double _playerFlash = 0;
  bool _enemyHidden = false;
  bool _playerHidden = false;
  double _enemySink = 0;
  double _playerSink = 0;

  // Setas de atributo (StatFxPainter).
  bool _statActive = false;
  bool _statUp = true;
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
  bool _evolving = false;
  bool _evolutionCancelled = false;
  String _evolveOld = '';
  String _evolveNew = '';
  int _evolveTick = 0;

  // Esfera.
  bool _ballVisible = false;
  double _ballX = 0, _ballY = 0, _ballRot = 0, _ballScale = 1;
  String _ballBase = 'sphere_ember';
  bool _ballOpen = false;
  int _ballFrame = 0;
  int _ballSwing = 0;

  // Transição de entrada (1 = tela preta, 0 = cena visível).
  double _transition = 1;
  BattleWipeStyle _wipeStyle = BattleWipeStyle.wild;

  bool _arrowOn = true;
  late final _Blink _blink;

  // Treinador adversário (entra antes de enviar a criatura).
  bool _trainerVisible = false;
  String _trainerSprite = '';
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

  Battle get b => widget.battle;

  static BattleWipeStyle _styleFor(Battle battle) => wipeStyleFor(
        isTrainer: battle.isTrainer,
        trainerSprite: battle.trainerSprite,
        enemyStronger: battle.enemy.level > battle.player.level,
      );

  @override
  void initState() {
    super.initState();
    _wipeStyle = _styleFor(b);
    _blink = _Blink(() {
      if (mounted) setState(() => _arrowOn = !_arrowOn);
    });
    _clock.addListener(_blink);
    unawaited(AudioService.instance.playAmbient('amb_battle_${b.battleBg}'));
    widget.ctrl.input.push(_onBtn);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _introTransition();
      if (mounted) _play(b.start());
    });
  }

  @override
  void dispose() {
    if (_forget != null && !_forget!.isCompleted) _forget!.complete('');
    widget.ctrl.input.remove(_onBtn);
    _clock.removeListener(_blink);
    _clock.dispose();
    _fx.dispose();
    unawaited(AudioService.instance.stopAmbient());
    super.dispose();
  }

  // ------------------------------------------------------------ animação base
  /// Executa uma animação por frames. Se [decorative] e as animações de
  /// batalha estiverem desligadas, aplica apenas o estado final.
  Future<void> _animateFrames(
    int frames,
    void Function(double t) apply, {
    bool decorative = false,
  }) async {
    if (!mounted) return;
    if (frames <= 0 || (decorative && !_animations)) {
      setState(() => apply(1));
      return;
    }
    await Timeline(_clock)
        .add(FxTracks.d(
          frames,
          from: 0,
          to: 1,
          onUpdate: (t) {
            if (mounted) setState(() => apply(t));
          },
        ))
        .play();
  }

  Future<void> _introTransition() async {
    if (!_animations) {
      if (mounted) setState(() => _transition = 0);
      return;
    }
    // A cena começa coberta e é revelada por uma varredura em faixas.
    final strong = _wipeStyle.strong;
    if (mounted) setState(() => _transition = 1);
    await _wait(6);
    await _animateFrames(
      FxTimings.introWipeFrames(strong),
      (t) => _transition = 1 - t,
      decorative: true,
    );
    if (!mounted) return;
    setState(() => _transition = 0);
    _fx.flash(
      frames: FxTimings.introFlashFrames(strong),
      maxAlpha: strong ? 0.95 : 0.85,
    );
    await _wait(FxTimings.introFlashFrames(strong));
  }

  Future<void> _trainerEnter(String sprite) async {
    if (sprite.isEmpty || FxAtlas.maybe(sprite) == null) return;
    setState(() {
      _trainerSprite = sprite;
      _trainerVisible = true;
      _trainerDx = 90;
      _trainerDy = 0;
      _trainerOpacity = 0;
      _trainerReveal = 0;
    });
    await _animateFrames(FxTimings.trainerSlide, (t) {
      final e = 1 - pow(1 - t, 3).toDouble();
      _trainerDx = 90 * (1 - e);
      _trainerOpacity = e;
      _trainerReveal = e;
      _trainerDy = -4 * sin(pi * t);
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _trainerDx = 0;
      _trainerDy = 0;
      _trainerOpacity = 1;
      _trainerReveal = 1;
    });
  }

  Future<void> _trainerExit() async {
    if (!_trainerVisible) return;
    await _animateFrames(FxTimings.trainerExit, (t) {
      _trainerDx = 70 * t;
      _trainerOpacity = 1 - t;
      _trainerReveal = 1 - t;
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _trainerVisible = false;
      _trainerDx = 0;
      _trainerOpacity = 1;
      _trainerReveal = 0;
    });
  }

  /// Envia a criatura com arremesso de esfera + materialização.
  Future<void> _sendOut(Side side) async {
    final enemy = side == Side.enemy;
    final d = _disp(side);
    final target = enemy ? const Offset(124, 34) : const Offset(38, 64);
    final start = enemy ? const Offset(146, 14) : const Offset(22, 84);

    if (!enemy) {
      setState(() {
        _ptrainerVisible = true;
        _ptrainerFrame = 0;
      });
      await _wait(FxTimings.sendOutPause);
    } else if (_trainerVisible) {
      await _wait(FxTimings.sendOutPause);
    }

    // Selvagem surge no lugar; treinador/jogador arremessam a esfera.
    final throwBall = !enemy || b.isTrainer;
    if (!mounted) return;
    setState(() => d.visible = false);
    if (throwBall) {
      setState(() {
        _ballVisible = true;
        _ballX = start.dx;
        _ballY = start.dy;
        _ballRot = 0;
        _ballScale = 1;
      });
      await _animateFrames(FxTimings.throwBall, (t) {
        _ballX = start.dx + (target.dx - start.dx) * t;
        _ballY = start.dy + (target.dy - start.dy) * t - 44 * sin(pi * t);
        _ballRot = t * 4 * pi;
        if (!enemy && _ptrainerVisible) {
          _ptrainerFrame = min(4, (t * 5).floor());
        }
      }, decorative: true);
      if (!mounted) return;
      setState(() {
        _ballVisible = false;
        _ballRot = 0;
        if (!enemy) _ptrainerVisible = false;
      });
      await _burst(target, Colors.white, count: 10, frames: FxTimings.burst);
      if (!mounted) return;
    }

    if (enemy && _trainerVisible) await _trainerExit();
    if (!mounted) return;

    setState(() {
      d.visible = true;
      _spawnCenter = target;
      _spawnT = 0;
      if (enemy) {
        _enemyScale = 0.15;
        _enemyOpacity = 0;
        _enemyDy = -10;
        _enemyFlash = 1;
      } else {
        _playerScale = 0.15;
        _playerOpacity = 0;
        _playerDy = 10;
        _playerFlash = 1;
      }
    });
    _fx.zoom(amount: 0.03, frames: FxTimings.materialize);
    await _animateFrames(FxTimings.materialize, (t) {
      final e = 1 - pow(1 - t, 3).toDouble();
      _spawnT = t;
      if (enemy) {
        _enemyScale = 0.15 + 0.85 * e;
        _enemyOpacity = e;
        _enemyDy = -10 * (1 - e);
        _enemyFlash = 1 - t;
      } else {
        _playerScale = 0.15 + 0.85 * e;
        _playerOpacity = e;
        _playerDy = 10 * (1 - e);
        _playerFlash = 1 - t;
      }
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _spawnT = 0;
      _enemyScale = _playerScale = 1;
      _enemyOpacity = _playerOpacity = 1;
      _enemyDy = _playerDy = 0;
      _enemyFlash = _playerFlash = 0;
    });

    // A barra de HP enche depois que a criatura termina de se materializar.
    final hpFull = d.hp;
    setState(() => d.hp = 0);
    await _animateFrames(
      FxTimings.hpBarFrames(0, hpFull.round(), d.maxHp),
      (t) => d.hp = hpFull * t,
      decorative: true,
    );
    if (!mounted) return;
    setState(() => d.hp = hpFull);
  }

  /// Recolhe a criatura para a esfera (feixe vermelho + encolhimento).
  Future<void> _recallBeam(Side side) async {
    final d = _disp(side);
    if (!d.visible) return;
    final enemy = side == Side.enemy;
    if (_animations) {
      _fx.tint(const Color(0xFFFF4030), frames: FxTimings.recall, amount: 0.16);
    }
    setState(() {
      if (enemy) {
        _enemyRecall = 0;
      } else {
        _playerRecall = 0;
      }
    });
    await _animateFrames(FxTimings.recall, (t) {
      final e = 1 - pow(1 - t, 2).toDouble();
      if (enemy) {
        _enemyRecall = t;
        _enemyScale = 1 - 0.85 * e;
        _enemyOpacity = 1 - t;
        _enemyDy = -8 * t;
      } else {
        _playerRecall = t;
        _playerScale = 1 - 0.85 * e;
        _playerOpacity = 1 - t;
        _playerDy = 8 * t;
      }
    }, decorative: true);
    if (!mounted) return;
    final center = _centerOf(side);
    setState(() {
      d.visible = false;
      _enemyRecall = _playerRecall = 0;
      _enemyScale = _playerScale = 1;
      _enemyOpacity = _playerOpacity = 1;
      _enemyDy = _playerDy = 0;
    });
    await _burst(center, const Color(0xFFFF4030), count: 5, frames: 12);
  }

  Future<void> _burst(Offset center, Color color,
      {int count = 8, int frames = FxTimings.burst}) async {
    if (!mounted) return;
    if (!_animations) return;
    setState(() {
      _fxActive = true;
      _fxCenter = center;
      _fxColor = color;
      _fxCount = count;
      _fxT = 0;
    });
    await _animateFrames(frames, (t) => _fxT = t, decorative: true);
    if (mounted) setState(() => _fxActive = false);
  }

  MoveAnim _animForEvent(BattleEvent e, ElementType type) {
    final found = MoveAnims.forId(e.moveId);
    if (found != null) return found;
    final spec =
        moveFxFor(e.anim, type, power: e.value, self: e.self, drain: e.drain);
    return MoveAnim(
      id: e.moveId,
      frames: spec.frames,
      impactAt: spec.impactAt,
      color: 'type',
      path: spec.path,
      projectile: spec.projectile,
      projectiles: spec.projectiles,
      arc: spec.arc,
      trail: spec.trail,
      spin: spec.spin,
      ring: spec.ring,
      status: spec.status,
      impactSprite: spec.impactSprite,
      impactCount: spec.impactCount,
      atoms: const [],
    );
  }

  void _applyAtom(MoveAnimAtom atom, MoveFxSpec spec) {
    switch (atom.kind) {
      case 'sfx':
        if (atom.sfx != null) {
          AudioService.instance.sfx(atom.sfx!);
        }
      case 'shake':
        _fx.shake(
          ampX: atom.amount > 0 ? atom.amount : 1.5,
          frames: atom.frames > 0 ? atom.frames : FxTimings.screenShakeShort,
        );
      case 'flash':
        _fx.flash(
          color: spec.color,
          frames: atom.frames > 0 ? atom.frames : 7,
          maxAlpha: atom.amount > 0 ? atom.amount.clamp(0.0, 1.0) : 0.3,
        );
      case 'tint':
        _fx.tint(
          spec.color,
          frames: atom.frames > 0 ? atom.frames : 9,
          amount: atom.amount > 0 ? atom.amount.clamp(0.0, 1.0) : 0.15,
        );
      case 'darken':
        _fx.darken(
          atom.amount.round().clamp(1, 3),
          frames: atom.frames > 0 ? atom.frames : 9,
        );
      case 'invert':
        _fx.invert(frames: atom.frames > 0 ? atom.frames : 6);
      case 'hideTarget':
        // Reservado para golpes que apagam o alvo (ex.: teletransporte).
        break;
    }
  }

  Future<void> _attackFx(BattleEvent e) async {
    final side = e.side ?? Side.player;
    final type = e.moveType ?? ElementType.normal;
    final anim = _animForEvent(e, type);
    final spec = anim.specFor(type);

    if (!_animations) {
      // Modo sem animações: mantém apenas o som de abertura do golpe.
      final start = anim.atoms.where((a) => a.kind == 'sfx' && a.frame == 0);
      if (start.isNotEmpty && start.first.sfx != null) {
        AudioService.instance.sfx(start.first.sfx!);
      } else {
        final any = anim.atoms.where((a) => a.kind == 'sfx');
        if (any.isNotEmpty && any.first.sfx != null) {
          AudioService.instance.sfx(any.first.sfx!);
        }
      }
      return;
    }

    final attacker =
        side == Side.player ? const Offset(38, 64) : const Offset(124, 34);
    final defender =
        side == Side.player ? const Offset(124, 34) : const Offset(38, 64);
    final from = e.self ? attacker : (e.drain ? defender : attacker);
    final to = e.self ? attacker : (e.drain ? attacker : defender);
    final power = e.value;
    var impactCameraDone = false;

    setState(() {
      _moveSpec = spec;
      _moveT = 0;
      _moveFrom = from;
      _moveTo = to;
    });

    await MoveAnimPlayer(anim).play(
      _clock,
      onUpdate: (t) {
        if (!mounted) return;
        setState(() {
          _moveT = t;
          if (power > 0 && !e.self) {
            final lunge = t < 0.5 ? sin(pi * t) : sin(pi * (1 - t));
            final dx = 20 * lunge;
            final dy = -10 * lunge;
            if (side == Side.player) {
              _playerDx = dx;
              _playerDy = dy;
            } else {
              _enemyDx = -dx;
              _enemyDy = -dy;
            }
          }
        });
        if (!impactCameraDone && t >= anim.impactAt) {
          impactCameraDone = true;
          _cameraImpact(power: power, self: e.self, from: from, to: to);
        }
      },
      onAtom: (atom) => _applyAtom(atom, spec),
    );
    if (!mounted) return;
    setState(() {
      _moveSpec = null;
      _moveT = 0;
      _playerDx = _playerDy = _enemyDx = _enemyDy = 0;
    });
  }

  void _cameraImpact({
    required num power,
    required bool self,
    required Offset from,
    required Offset to,
  }) {
    final strong = power >= 60;
    final zoom =
        self ? 0.035 : (0.03 + power / 1200).clamp(0.03, 0.09).toDouble();
    _fx.zoom(
      amount: zoom,
      frames: strong ? FxTimings.cameraZoomStrong : FxTimings.cameraZoom,
    );
    if (self) return;
    final delta = to - from;
    final length = delta.distance;
    if (length <= 0) return;
    final shift = strong ? 3.0 : 2.0;
    _fx.pan(
      dx: delta.dx / length * shift,
      dy: delta.dy / length * shift,
      frames: FxTimings.cameraPan,
    );
  }

  Future<void> _hitFlash(BattleEvent e) async {
    final side = e.side ?? Side.enemy;
    final damage = e.value > 0;
    if (!_animations) return;
    await _animateFrames(FxTimings.hitFlash, (t) {
      if (damage) {
        // No Red o atingido some/volta (não é um flash branco).
        final hidden = (t * FxTimings.hitBlinks * 2).floor().isEven;
        final dx = t < 0.5 ? 2.0 : -2.0;
        if (side == Side.enemy) {
          _enemyHidden = hidden;
          _enemyDx = dx;
        } else {
          _playerHidden = hidden;
          _playerDx = dx;
        }
      } else {
        final k = sin(pi * t);
        if (side == Side.enemy) {
          _enemyScale = 1 + 0.10 * k;
        } else {
          _playerScale = 1 + 0.10 * k;
        }
      }
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _enemyHidden = _playerHidden = false;
      _enemyDx = _playerDx = 0;
      _enemyScale = _playerScale = 1;
    });
  }

  Future<void> _fall(Side side) async {
    // Desmaio do Red: o sprite afunda e é recortado por baixo, sem girar/fade.
    await _animateFrames(FxTimings.faintFall, (t) {
      if (side == Side.enemy) {
        _enemySink = t;
      } else {
        _playerSink = t;
      }
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _disp(side).visible = false;
      _enemySink = _playerSink = 0;
    });
  }

  Future<bool> _evolveFx(String oldSpecies, String newSpecies) async {
    if (!_animations) return true;
    setState(() {
      _evolving = true;
      _evolutionCancelled = false;
      _evolveOld = oldSpecies;
      _evolveNew = newSpecies;
      _evolveTick = 0;
    });
    await _animateFrames(FxTimings.evolveFx + FxTimings.evolveFx ~/ 2, (t) {
      final phase = (t * 12).floor();
      _evolveTick = phase % 2;
      _playerScale = 1 + 0.12 * sin(pi * t);
      if (phase % 4 == 0) {
        _fx.flash(color: const Color(0xFFFFF070), frames: 4, maxAlpha: 0.35);
      }
    }, decorative: false);
    final cancelled = _evolutionCancelled;
    if (!mounted) return !cancelled;
    setState(() {
      _evolving = false;
      _evolveTick = 0;
      _playerScale = 1;
    });
    return !cancelled;
  }

  // ------------------------------------------------------------ esfera
  String _typedSphere(Side side) {
    final sp = Data.species[_disp(side).species];
    final type = sp?.type ?? ElementType.normal;
    return switch (type) {
      ElementType.fire => 'sphere_ember',
      ElementType.water || ElementType.ice => 'sphere_drop',
      ElementType.grass || ElementType.bug => 'sphere_leaf',
      ElementType.flying => 'sphere_gale',
      ElementType.electric => 'sphere_volt',
      _ => 'sphere_ember',
    };
  }

  String _ballSprite(String ballId) => switch (ballId) {
        'ball_great' => 'sphere_great',
        'ball_ultra' => 'sphere_ultra',
        'ball_master' => 'sphere_master',
        _ => _typedSphere(Side.enemy),
      };

  Future<void> _throwBall() async {
    setState(() {
      _ballVisible = true;
      _ballBase = _ballSprite(b.ballUsed);
      _ballOpen = false;
      _ballSwing = 0;
      _ballFrame = 0;
      _ballX = 28;
      _ballY = 82;
      _ballRot = 0;
      _ballScale = 1;
      _pe.visible = false;
    });
    await _animateFrames(FxTimings.throwBall, (t) {
      _ballX = 28 + (124 - 28) * t;
      _ballY = 82 + (34 - 82) * t - 46 * sin(pi * t);
      _ballRot = t * 6 * pi;
      _ballFrame = (t * 16).floor();
      if (t > 0.7) _pe.visible = false;
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _ballX = 124;
      _ballY = 34;
      _ballRot = 0;
      _ballFrame = 0;
      _ballOpen = true;
    });
    AudioService.instance.sfx('sfx_ball_open');
  }

  Future<void> _shakeBall(BattleEvent e) async {
    setState(() => _ballOpen = false);
    for (var i = 0; i < e.value; i++) {
      await _animateFrames(FxTimings.shakeBall, (t) {
        _ballRot = sin(t * pi * 2) * 0.5;
        _ballScale = 1 + 0.12 * sin(t * pi);
        _ballSwing = sin(t * pi * 2) >= 0 ? 1 : -1;
      }, decorative: true);
      if (!mounted) return;
      setState(() {
        _ballRot = 0;
        _ballScale = 1;
        _ballSwing = 0;
      });
      // "Clique" da Esfera após cada balanço.
      AudioService.instance.sfx('sfx_ball_click');
      await _burst(Offset(_ballX, _ballY), Colors.white, count: 5, frames: 9);
      await _wait(FxTimings.ballPause);
    }
  }

  Future<void> _ballBlocked() async {
    // O treinador desvia a Esfera antes dela tocar a criatura.
    setState(() {
      _pe.visible = true;
      _ballVisible = true;
      _ballOpen = false;
      _ballRot = 0;
      _ballScale = 1;
    });
    await _animateFrames(FxTimings.ballBreak + 6, (t) {
      _ballX = 124 + 46 * t;
      _ballY = 34 - 34 * sin(pi * t) + 44 * t;
      _ballRot = t * 10 * pi;
      _ballScale = 1 - 0.35 * t;
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _ballVisible = false;
      _ballRot = 0;
      _ballScale = 1;
    });
    await _burst(const Offset(140, 52), const Color(0xFFE8C020),
        count: 6, frames: 12);
  }

  Future<void> _ballBreak() async {
    setState(() {
      _ballVisible = false;
      _ballOpen = false;
      _pe.visible = true;
      _enemyDx = -26;
      _enemyOpacity = 0;
      _enemyScale = 1;
    });
    await _animateFrames(FxTimings.ballBreak, (t) {
      final ease = 1 - (1 - t) * (1 - t) * (1 - t);
      _enemyDx = -26 * (1 - ease);
      _enemyOpacity = t;
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _enemyDx = 0;
      _enemyOpacity = 1;
    });
  }

  Future<void> _captureSuccess() async {
    await _animateFrames(
        FxTimings.captureSuccess, (t) => _ballScale = 1 + 0.20 * sin(pi * t),
        decorative: true);
    if (!mounted) return;
    setState(() => _ballScale = 1);
    await _burst(
      Offset(_ballX, _ballY),
      const Color(0xFFFFD838),
      count: 12,
      frames: 31,
    );
    await _burst(
      Offset(_ballX, _ballY),
      Colors.white,
      count: 8,
      frames: 20,
    );
  }

  // ------------------------------------------------------------ reprodução
  Future<void> _play(List<BattleEvent> evs) async {
    if (!mounted) return;
    setState(() => _phase = _Phase.busy);
    for (final e in evs) {
      if (!mounted) return;
      await _apply(e);
    }
    if (!mounted) return;
    if (_pendingEnd != null) {
      await _wait(FxTimings.endPause);
      if (mounted && _animations) {
        _fx.fadeTo(Colors.black, frames: FxTimings.battleFadeOut);
        await _wait(FxTimings.battleFadeOut);
      }
      if (mounted) widget.ctrl.finishBattle(_pendingEnd!);
      return;
    }
    if (_needSwitch) {
      _needSwitch = false;
      final first = b.playerTeam.indexWhere((c) => !c.fainted);
      setState(() {
        _phase = _Phase.forced;
        _cursor = max(0, first);
        _text = Data.string(
          'battle_choose_next',
          'Escolha a próxima criatura.',
        );
      });
      return;
    }
    setState(() {
      _phase = _Phase.main;
      _cursor = 0;
      _text = Data.format(
        'battle_what_do',
        {'name': b.player.name},
        'O que ${b.player.name} vai fazer?',
      );
    });
  }

  _Disp _disp(Side? s) => s == Side.player ? _pp : _pe;

  Future<void> _apply(BattleEvent e) async {
    switch (e.kind) {
      case EvKind.msg:
        await _say(e.text);
      case EvKind.shiny:
        AudioService.instance.sfx('sfx_shiny', priority: 88);
        _fx.flash(
          color: const Color(0xFFFFF080),
          frames: 8,
          maxAlpha: 0.55,
        );
        await _wait(FxTimings.shortPause);
      case EvKind.useMove:
        await _attackFx(e);
      case EvKind.hp:
        await _hitFlash(e);
        await _animateHp(e);
      case EvKind.crit:
        AudioService.instance.sfx('sfx_crit', priority: 85);
        await _wait(FxTimings.shortPause);
      case EvKind.miss:
        AudioService.instance.sfx('sfx_miss');
        await _dodge(e.side ?? Side.enemy);
      case EvKind.effectiveness:
        await _effectiveness(e);
      case EvKind.statusChange:
        setState(() => _disp(e.side).status = e.status);
        if (e.status != Status.none) {
          await _statusFx(e);
        }
      case EvKind.statChange:
        final up = e.value > 0;
        AudioService.instance.sfx(up ? 'sfx_stat_up' : 'sfx_stat_down');
        await _statAnimation(e.side ?? Side.enemy, up);
      case EvKind.statusTick:
        await _statusTick(e);
      case EvKind.statusBlock:
        await _statusBlock(e);
      case EvKind.lowHp:
        await AudioService.instance.startLowHp();
      case EvKind.multiHitCount:
        AudioService.instance.sfx('sfx_move_multi');
        await _say(Data.format(
          'battle_hits',
          {'count': '${e.value}'},
          'Acertou ${e.value} vezes!',
        ));
      case EvKind.recoil:
        AudioService.instance.sfx('sfx_hit_weak');
        await _recoilFx(e);
      case EvKind.drain:
        AudioService.instance.sfx('sfx_heal');
        await _healFx(e);
      case EvKind.cry:
        await AudioService.instance.cry(e.species);
        await _wait(FxTimings.shortPause);
      case EvKind.faint:
        AudioService.instance.sfx('sfx_faint', priority: 84);
        final sp = e.species.isNotEmpty ? e.species : _disp(e.side).species;
        await AudioService.instance.cry(sp);
        if (e.side == Side.player) {
          await AudioService.instance.stopLowHp();
        }
        await _fall(e.side ?? Side.enemy);
      case EvKind.trainerIn:
        await _trainerEnter(e.sprite);
      case EvKind.recall:
        if (e.side == Side.player) {
          await AudioService.instance.stopLowHp();
        }
        AudioService.instance.sfx('sfx_switch');
        await _recallBeam(e.side ?? Side.player);
      case EvKind.sendOut:
        final d = _disp(e.side);
        setState(() {
          d
            ..name = e.name
            ..level = e.level
            ..species = e.species
            ..shiny = e.shiny
            ..hp = e.hp.toDouble()
            ..maxHp = e.maxHp
            ..xp = e.value
            ..status = e.status
            ..visible = false;
        });
        await _sendOut(e.side ?? Side.player);
        await AudioService.instance.cry(e.species);
        if (e.side == Side.player) {
          if (d.hp > 0 && d.hp <= d.maxHp / 5) {
            await AudioService.instance.startLowHp();
          } else {
            await AudioService.instance.stopLowHp();
          }
        }
      case EvKind.xp:
        setState(() => _pp.xp = e.value);
        await _wait(FxTimings.mediumPause);
      case EvKind.levelUp:
        await _levelUp(e);
      case EvKind.evolve:
        await _levelUp(e);
      case EvKind.learnPrompt:
        await _forgetMove(e);
      case EvKind.shake:
        AudioService.instance.sfx('sfx_ball_shake');
        await _shakeBall(e);
      case EvKind.ballThrow:
        AudioService.instance.sfx('sfx_ball_throw');
        await _throwBall();
      case EvKind.ballBlocked:
        AudioService.instance.sfx('sfx_ball_break', priority: 72);
        await _ballBlocked();
      case EvKind.ballBreak:
        AudioService.instance.sfx('sfx_ball_break');
        await _ballBreak();
      case EvKind.caught:
        AudioService.instance.sfx('sfx_ball_success', priority: 68);
        await _captureSuccess();
        await AudioService.instance.playJingle('jingle_capture');
      case EvKind.needSwitch:
        _needSwitch = true;
        await AudioService.instance.stopLowHp();
      case EvKind.end:
        _pendingEnd = e.result;
        await AudioService.instance.stopLowHp();
    }
  }

  Future<void> _forgetMove(BattleEvent e) async {
    final move = b.pendingLearnMove;
    if (move == null) return;
    final done = Completer<String>();
    _forget = done;
    if (mounted) {
      setState(() {
        _phase = _Phase.forget;
        _cursor = 0;
        _text = Data.format(
          'battle_learn',
          {'name': e.name, 'move': move.name},
          '${e.name} quer aprender ${move.name}!',
        );
      });
    }
    final msg = await done.future;
    if (!mounted) return;
    setState(() => _phase = _Phase.busy);
    if (msg.isNotEmpty) await _say(msg);
  }

  Future<void> _levelUp(BattleEvent e) async {
    final evolved = _pp.species.isNotEmpty && e.species != _pp.species;
    if (evolved) {
      final oldSpecies = _pp.species;
      final oldName = _pp.name;
      final jingle = AudioService.instance.playJingle('jingle_evolution');
      final ok = await _evolveFx(oldSpecies, e.species);
      await jingle;
      if (!mounted) return;
      setState(() {
        _pp
          ..level = e.level
          ..hp = e.hp.toDouble()
          ..maxHp = e.maxHp
          ..xp = e.value
          ..status = e.status;
        if (ok) {
          _pp
            ..species = e.species
            ..name = e.name;
        } else {
          _pp
            ..species = oldSpecies
            ..name = oldName;
        }
      });
    } else {
      await AudioService.instance.playJingle('jingle_levelup');
      if (!mounted) return;
      setState(() {
        _pp
          ..name = e.name
          ..level = e.level
          ..hp = e.hp.toDouble()
          ..maxHp = e.maxHp
          ..xp = e.value
          ..status = e.status;
      });
    }
    await _wait(FxTimings.longPause);
  }

  Future<void> _dodge(Side side) async {
    if (!_animations) return;
    await _animateFrames(12, (t) {
      final dx = sin(t * pi * 2) * 10;
      if (side == Side.enemy) {
        _enemyDx = dx;
      } else {
        _playerDx = dx;
      }
    }, decorative: true);
    if (!mounted) return;
    setState(() => _enemyDx = _playerDx = 0);
  }

  Future<void> _effectiveness(BattleEvent e) async {
    final mult = e.multiplier;
    String? text;
    var sfx = 'sfx_hit_normal';
    if (mult > 1) {
      sfx = 'sfx_hit_super';
      text = Data.string('battle_super', 'É super efetivo!');
    } else if (mult > 0 && mult < 1) {
      sfx = 'sfx_hit_weak';
      text = Data.string('battle_not_very', 'Não é muito efetivo...');
    } else if (mult <= 0) {
      sfx = 'sfx_hit_weak';
    }
    AudioService.instance.sfx(sfx, priority: 80);
    if (text != null) await _say(text);
  }

  String _statusSfx(Status s) => switch (s) {
        Status.poison => 'sfx_status_poison',
        Status.burn => 'sfx_status_burn',
        Status.paralysis => 'sfx_status_paralysis',
        Status.sleep => 'sfx_status_sleep',
        Status.freeze => 'sfx_status_freeze',
        Status.none => 'sfx_status',
      };

  Offset _centerOf(Side? side) =>
      side == Side.player ? const Offset(38, 64) : const Offset(124, 34);

  Future<void> _statusFx(BattleEvent e) async {
    AudioService.instance.sfx(_statusSfx(e.status));
    if (!_animations) return;
    final profile = statusFxFor(e.status);
    _fx.flash(color: profile.color, frames: 8, maxAlpha: profile.flashAlpha);
    _fx.tint(profile.color, frames: 12, amount: profile.tintAmount);
    _fx.zoom(amount: 0.025, frames: 10);
    await _runStatusFx(e.side, profile, FxTimings.statusApply);
  }

  Future<void> _runStatusFx(
      Side? side, StatusFxProfile profile, int frames) async {
    if (!mounted) return;
    setState(() {
      _statusFxActive = true;
      _statusFxT = 0;
      _statusFxCenter = _centerOf(side);
      _statusFxProfile = profile;
    });
    await _animateFrames(frames, (t) => _statusFxT = t, decorative: true);
    if (!mounted) return;
    setState(() => _statusFxActive = false);
  }

  Future<void> _statusTick(BattleEvent e) async {
    AudioService.instance.sfx(_statusSfx(e.status));
    if (!_animations) return;
    final side = e.side ?? Side.enemy;
    final profile = statusFxFor(e.status);
    _fx.tint(profile.color, frames: 12, amount: profile.tintAmount);
    await _animateFrames(12, (t) {
      final hidden = (t * 6).floor().isEven;
      final dx = sin(t * pi * 8) * 2;
      if (side == Side.enemy) {
        _enemyHidden = hidden;
        _enemyDx = dx;
      } else {
        _playerHidden = hidden;
        _playerDx = dx;
      }
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _enemyHidden = _playerHidden = false;
      _enemyDx = _playerDx = 0;
    });
    await _runStatusFx(side, profile, 12);
  }

  Future<void> _statusBlock(BattleEvent e) async {
    final status = e.status;
    AudioService.instance.sfx(_statusSfx(status));
    if (!_animations) return;
    final side = e.side ?? Side.enemy;
    final profile = statusFxFor(status);
    if (status == Status.paralysis) {
      await _animateFrames(12, (t) {
        final dx = sin(t * pi * 10) * 3;
        if (side == Side.enemy) {
          _enemyDx = dx;
        } else {
          _playerDx = dx;
        }
      }, decorative: true);
      if (mounted) setState(() => _enemyDx = _playerDx = 0);
    }
    await _runStatusFx(side, profile, 14);
  }

  Future<void> _statAnimation(Side side, bool up) async {
    if (!_animations) return;
    final color = up ? const Color(0xFF60C8D8) : const Color(0xFFC04070);
    setState(() {
      _statActive = true;
      _statUp = up;
      _statT = 0;
      _statCenter = _centerOf(side);
      _statColor = color;
    });
    _fx.flash(color: color, frames: 6, maxAlpha: 0.18);
    _fx.zoom(amount: up ? 0.025 : 0.02, frames: 12);
    await _animateFrames(FxTimings.statChange, (t) => _statT = t,
        decorative: true);
    if (!mounted) return;
    setState(() {
      _statActive = false;
      _statT = 0;
    });
  }

  Future<void> _recoilFx(BattleEvent e) async {
    if (!_animations) return;
    _fx.tint(const Color(0xFFE05020), frames: 10, amount: 0.18);
    final side = e.side ?? Side.player;
    await _animateFrames(10, (t) {
      final dx = sin(t * pi * 4) * 2;
      if (side == Side.enemy) {
        _enemyDx = dx;
      } else {
        _playerDx = dx;
      }
    }, decorative: true);
    if (mounted) setState(() => _enemyDx = _playerDx = 0);
  }

  Future<void> _healFx(BattleEvent e) async {
    if (!_animations) return;
    await _burst(_centerOf(e.side), const Color(0xFF70E070),
        count: 6, frames: 16);
  }

  Future<void> _say(String t) async {
    if (!mounted) return;
    if (t.isEmpty) {
      await _wait(FxTimings.messageHold);
      return;
    }
    final perChar = FxTimings.textFramesPerChar(
      widget.ctrl.state.options['textSpeed'] as String?,
    );
    final total = max(1, t.length * perChar);
    await Timeline(_clock)
        .add(FxTracks.integer(
          total,
          from: 0,
          to: t.length,
          onUpdate: (n) {
            if (!mounted) return;
            final end = n.clamp(0, t.length);
            setState(() => _text = t.substring(0, end));
          },
        ))
        .play();
    if (!mounted) return;
    setState(() => _text = t);
    await _wait(FxTimings.messageHold);
  }

  /// Espera em frames (cancelável por [FrameClock.skip]).
  Future<void> _wait(int frames) async {
    if (!mounted || frames <= 0) return;
    await Timeline(_clock).add(wait(frames)).play();
  }

  Future<void> _animateHp(BattleEvent e) async {
    final d = _disp(e.side);
    final start = d.hp;
    final target = e.hp.toDouble();
    setState(() => d.maxHp = e.maxHp);
    await _animateFrames(
      FxTimings.hpBarFrames(start.round(), target.round(), e.maxHp),
      (t) => d.hp = start + (target - start) * t,
    );
    if (!mounted) return;
    setState(() => d.hp = target);
    await _wait(FxTimings.hpPause);
  }

  // ------------------------------------------------------------ entrada
  void _onBtn(Btn btn) {
    if (_phase != _Phase.busy) {
      if (btn == Btn.up ||
          btn == Btn.down ||
          btn == Btn.left ||
          btn == Btn.right) {
        AudioService.instance.sfx('sfx_cursor');
      } else if (btn == Btn.a) {
        AudioService.instance.sfx('sfx_select');
      }
    }
    if (_phase == _Phase.forget) {
      final n = b.player.moves.length + 1;
      if (btn == Btn.up || btn == Btn.down) {
        AudioService.instance.sfx('sfx_cursor');
        setState(() {
          final step = btn == Btn.up ? -1 : 1;
          _cursor = (_cursor + step + n) % n;
        });
      } else if (btn == Btn.a || btn == Btn.b) {
        if (btn == Btn.b) AudioService.instance.sfx('sfx_cancel');
        final choice = btn == Btn.b
            ? -1
            : (_cursor >= b.player.moves.length ? -1 : _cursor);
        setState(() => _phase = _Phase.busy);
        final done = _forget;
        _forget = null;
        done?.complete(b.resolveForget(choice));
      }
      return;
    }
    switch (_phase) {
      case _Phase.busy:
        if (_evolving && btn == Btn.b) {
          _evolutionCancelled = true;
          _clock.skip();
          unawaited(AudioService.instance.skipDecorative());
        } else if (btn == Btn.a || btn == Btn.b) {
          _clock.skip();
          unawaited(AudioService.instance.skipDecorative());
        }
      case _Phase.main:
        _grid(btn, 4);
        if (btn == Btn.a) _selectMain();
      case _Phase.moves:
        _grid(btn, max(1, b.player.moves.length));
        if (btn == Btn.b) _toMain();
        if (btn == Btn.a) _selectMove();
      case _Phase.bag:
        _list(btn, max(1, _bagEntries.length));
        if (btn == Btn.b) _toMain();
        if (btn == Btn.a) _selectBag();
      case _Phase.team:
      case _Phase.forced:
      case _Phase.bagTarget:
        _list(btn, b.playerTeam.length);
        if (btn == Btn.b && _phase == _Phase.team) _toMain();
        if (btn == Btn.b && _phase == _Phase.bagTarget) {
          setState(() {
            _phase = _Phase.bag;
            _cursor = 0;
          });
        }
        if (btn == Btn.a) _selectTeam();
      case _Phase.forget:
        break;
    }
  }

  void _tap(int i) {
    setState(() => _cursor = i);
    _onBtn(Btn.a);
  }

  void _grid(Btn btn, int n) {
    setState(() {
      var c = _cursor;
      if (btn == Btn.left && c % 2 == 1) c--;
      if (btn == Btn.right && c % 2 == 0 && c + 1 < n) c++;
      if (btn == Btn.up && c >= 2) c -= 2;
      if (btn == Btn.down && c + 2 < n) c += 2;
      _cursor = c;
    });
  }

  void _list(Btn btn, int n) {
    if (n <= 0) return;
    setState(() {
      if (btn == Btn.up) _cursor = (_cursor - 1 + n) % n;
      if (btn == Btn.down) _cursor = (_cursor + 1) % n;
    });
  }

  void _toMain() => setState(() {
        _phase = _Phase.main;
        _cursor = 0;
        _text = Data.format(
          'battle_what_do',
          {'name': b.player.name},
          'O que ${b.player.name} vai fazer?',
        );
      });

  static const int _bagRows = 4;

  List<_BagEntry> get _bagEntries {
    final out = <_BagEntry>[];
    for (final item in Data.items.values) {
      final n = b.state.itemCount(item.id);
      if (n <= 0) continue;
      final kind = item.effect['kind'] as String? ?? 'heal';
      if (item.isMedicine &&
          (kind == 'heal' || kind == 'status' || kind == 'revive')) {
        out.add(_BagEntry(
          label: '${item.name.toUpperCase()} x$n',
          desc: item.desc,
          iconAsset: item.iconAsset,
          medicineId: item.id,
        ));
      } else if (item.isBall) {
        out.add(_BagEntry(
          label: '${item.name.toUpperCase()} x$n',
          desc: item.desc,
          iconAsset: item.iconAsset,
          ballId: item.id,
        ));
      }
    }
    out.add(_BagEntry(
      label: Data.string('battle_back', 'VOLTAR'),
      desc: Data.string('battle_back_desc', 'Voltar ao menu.'),
      back: true,
    ));
    return out;
  }

  int get _bagStart {
    final maxStart = max(0, _bagEntries.length - _bagRows);
    return (_cursor - (_bagRows - 1)).clamp(0, maxStart);
  }

  List<_BagEntry> get _bagView {
    final all = _bagEntries;
    final start = _bagStart;
    final end = min(all.length, start + _bagRows);
    return all.sublist(start, end);
  }

  _BagEntry? get _bagSelected {
    final all = _bagEntries;
    if (all.isEmpty) return null;
    return all[_cursor.clamp(0, all.length - 1)];
  }

  String get _bagDesc => _bagSelected?.desc ?? '';

  void _selectMain() {
    switch (_cursor) {
      case 0:
        setState(() {
          _phase = _Phase.moves;
          _cursor = 0;
        });
      case 1:
        setState(() {
          _phase = _Phase.team;
          _cursor = b.playerIdx;
          _text = Data.string(
            'battle_choose_creature',
            'Escolha uma criatura.',
          );
        });
      case 2:
        setState(() {
          _phase = _Phase.bag;
          _cursor = 0;
          _text = '';
        });
      case 3:
        _play(b.run());
    }
  }

  void _selectMove() {
    final moves = b.player.moves;
    if (moves.isEmpty || moves.every((m) => m.pp <= 0)) {
      _play(b.fight(-1));
      return;
    }
    if (_cursor >= moves.length) return;
    if (moves[_cursor].pp <= 0) {
      setState(() => _text = Data.string(
            'battle_no_pp',
            'Sem PP para esse golpe!',
          ));
      return;
    }
    _play(b.fight(_cursor));
  }

  void _selectBag() {
    final all = _bagEntries;
    if (_cursor < 0 || _cursor >= all.length) return;
    final entry = all[_cursor];
    if (entry.back) {
      _toMain();
      return;
    }
    if (entry.medicineId != null) {
      final id = entry.medicineId!;
      final name = Data.items[id]?.name ?? 'Item';
      if (b.state.itemCount(id) <= 0) {
        setState(() => _text = Data.format(
              'battle_no_item',
              {'name': name},
              'Você não tem $name!',
            ));
        return;
      }
      _pendingItem = id;
      setState(() {
        _phase = _Phase.bagTarget;
        _cursor = b.playerIdx;
        _text = Data.format(
          'battle_use_on_who',
          {'name': name},
          'Usar $name em quem?',
        );
      });
      return;
    }
    if (entry.ballId != null) {
      _play(b.useBall(entry.ballId!));
    }
  }

  void _selectTeam() {
    final i = _cursor;
    if (i < 0 || i >= b.playerTeam.length) return;
    final c = b.playerTeam[i];
    if (_phase == _Phase.bagTarget) {
      _play(b.useMedicine(i, _pendingItem));
      return;
    }
    if (c.fainted) {
      setState(() => _text = Data.format(
            'battle_no_energy',
            {'name': c.name},
            '${c.name} está sem energia!',
          ));
      return;
    }
    if (i == b.playerIdx) {
      setState(() => _text = Data.format(
            'battle_already_in',
            {'name': c.name},
            '${c.name} já está em batalha!',
          ));
      return;
    }
    if (_phase == _Phase.forced) {
      _play(b.forceSwitch(i));
    } else {
      _play(b.switchTo(i));
    }
  }

  // ------------------------------------------------------------ interface
  @override
  Widget build(BuildContext context) {
    final showTeam = _phase == _Phase.team ||
        _phase == _Phase.forced ||
        _phase == _Phase.bagTarget;
    final weather = battleWeatherKind(b.battleWeather);
    final dayPhase = battleDayPhaseKind(b.battleDayPhase);
    return BattleViewport(
      background: b.battleBg,
      weather: weather,
      dayPhase: dayPhase,
      child: FxLayer(
        clock: _clock,
        controller: _fx,
        child: Container(
          color: Gb.bg,
          child: Stack(children: [
            Positioned(
              left: 0,
              top: 0,
              width: Gb.screenW,
              height: 98,
              child: Image.asset(
                battleBgAsset(b.battleBg),
                width: Gb.screenW,
                height: 98,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.none,
              ),
            ),
            Positioned.fill(
              child: BattleClimateOverlay(
                weather: weather,
                dayPhase: dayPhase,
              ),
            ),
            // inimigo
            Positioned(
                left: 4,
                top: 6,
                width: 84,
                child: _infoBox(_pe, player: false)),
            Positioned(
              left: 92 + _enemyDx,
              top: 2 + _enemyDy,
              width: 64,
              height: 64,
              child: _creatureSprite(_pe, enemy: true),
            ),
            if (_trainerVisible)
              Positioned.fill(
                child: TrainerVsBar(
                  name: b.trainerName,
                  sprite: _trainerSprite,
                  reveal: _trainerReveal,
                  dx: _trainerDx,
                  dy: _trainerDy,
                  spriteOpacity: _trainerOpacity,
                ),
              ),
            // jogador
            Positioned(
              left: 6 + _playerDx,
              top: 33 + _playerDy,
              width: 64,
              height: 64,
              child: _creatureSprite(_pp, enemy: false),
            ),
            if (_evolving)
              Positioned(
                left: 6,
                top: 33,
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
                top: 38,
                width: 56,
                height: 56,
                child: FxSpriteView(
                  name: 'trainer_player_back',
                  frame: _ptrainerFrame,
                  width: 56,
                  height: 56,
                ),
              ),
            Positioned(
                left: 72,
                top: 64,
                width: 86,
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
                      painter: _BurstPainter(_fxT, _fxColor, _fxCount)),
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
                      center: const Offset(124, 34),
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
                      center: const Offset(38, 64),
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
            // caixa inferior
            Positioned(left: 0, right: 0, top: 98, bottom: 0, child: _bottom()),
            if (showTeam)
              Positioned(
                  left: 0, right: 0, top: 0, height: 98, child: _teamPanel()),
            if (_transition > 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                      painter: _WipePainter(_transition, _wipeStyle)),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _creatureSprite(_Disp d, {required bool enemy}) {
    if (!d.visible || d.species.isEmpty) return const SizedBox.shrink();
    if (identical(d, _pp) && _evolving) return const SizedBox.shrink();
    final sp = Data.species[d.species];
    if (sp == null) return const SizedBox.shrink();
    Widget img = CreatureSprite(
      asset: enemy ? sp.frontAsset : sp.backAsset,
      size: 64,
      shiny: d.shiny,
    );
    final flash = enemy ? _enemyFlash : _playerFlash;
    if (flash > 0.01) {
      img = ColorFiltered(
        colorFilter: ColorFilter.mode(
          Colors.white.withValues(alpha: flash.clamp(0.0, 1.0)),
          BlendMode.srcATop,
        ),
        child: img,
      );
    }
    final recall = enemy ? _enemyRecall : _playerRecall;
    if (recall > 0.01) {
      img = ColorFiltered(
        colorFilter: ColorFilter.mode(
          const Color(0xFFFF4030).withValues(alpha: recall.clamp(0.0, 1.0)),
          BlendMode.srcATop,
        ),
        child: img,
      );
    }
    final rot = enemy ? _enemyRot : _playerRot;
    final scale = enemy ? _enemyScale : _playerScale;
    var opacity = enemy ? _enemyOpacity : _playerOpacity;
    final hidden = enemy ? _enemyHidden : _playerHidden;
    if (hidden) opacity = 0;
    final sink = enemy ? _enemySink : _playerSink;
    Widget out = Transform.rotate(
      angle: rot,
      child: Transform.scale(
        scale: scale,
        child: Opacity(opacity: opacity.clamp(0.0, 1.0), child: img),
      ),
    );
    if (sink > 0) {
      out = ClipRect(
        clipper: _BottomClip(1 - sink.clamp(0.0, 1.0)),
        child: Transform.translate(offset: Offset(0, 48 * sink), child: out),
      );
    }
    return out;
  }

  Widget _evolveSprite() {
    final species = _evolveTick.isEven ? _evolveOld : _evolveNew;
    final sp = Data.species[species];
    if (sp == null) return const SizedBox.shrink();
    return ColorFiltered(
      colorFilter: ColorFilter.mode(
        const Color(0xFF101020).withValues(alpha: 0.92),
        BlendMode.srcATop,
      ),
      child: PixelImage(sp.backAsset, size: 64),
    );
  }

  Widget _infoBox(_Disp d, {required bool player}) {
    if (d.species.isEmpty) return const SizedBox.shrink();
    final statusName = _statusSprite(d.status);
    return HudBox(
      padding: const EdgeInsets.fromLTRB(3, 2, 3, 2),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(children: [
              Expanded(
                child: PixelText(
                  d.name.toUpperCase(),
                  maxWidth: player ? 48 : 46,
                ),
              ),
              if (statusName != null)
                Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: FxSpriteView(name: statusName, width: 8, height: 8),
                ),
              PixelText(
                '${Data.string('stat_level', 'Nv')}${d.level}',
              ),
            ]),
            const SizedBox(height: 1),
            HudBar(
                fraction: d.maxHp == 0 ? 0 : d.hp / d.maxHp,
                width: player ? 64.0 : 60.0,
                height: 6),
            if (player)
              Row(children: [
                PixelText('${d.hp.round()}/${d.maxHp}', scale: 0.8),
                const Spacer(),
                HudBar(
                    fraction: d.xp / 100, width: 34.0, height: 4.0, exp: true),
                const SizedBox(width: 1),
                _arrowOn
                    ? const FxSpriteView(
                        name: 'hud_arrow_down_a', width: 6, height: 6)
                    : const FxSpriteView(
                        name: 'hud_arrow_down_b', width: 6, height: 6),
              ]),
          ]),
    );
  }

  String? _statusSprite(Status status) => switch (status) {
        Status.poison => 'hud_status_psn',
        Status.burn => 'hud_status_brn',
        Status.paralysis => 'hud_status_par',
        Status.sleep => 'hud_status_slp',
        Status.freeze => 'hud_status_frz',
        Status.none => null,
      };

  Widget _bottom() {
    final move = (_phase == _Phase.moves && _cursor < b.player.moves.length)
        ? b.player.moves[_cursor]
        : null;
    return HudBox(
      padding: const EdgeInsets.all(4),
      child: switch (_phase) {
        _Phase.main => Row(children: [
            Expanded(child: _dialogue(_text, cols: 13, arrow: _arrowOn)),
            SizedBox(
              width: 74,
              child: Wrap(children: [
                for (var i = 0; i < 4; i++)
                  SizedBox(
                    width: 37,
                    child: MenuRow(
                      label: [
                        Data.string('battle_fight', 'LUTAR'),
                        Data.string('battle_creature', 'CRIATURA'),
                        Data.string('battle_bag', 'MOCHILA'),
                        Data.string('battle_run', 'FUGIR'),
                      ][i],
                      selected: i == _cursor,
                      height: 18,
                      onTap: () => _tap(i),
                    ),
                  ),
              ]),
            ),
          ]),
        _Phase.moves => Row(children: [
            SizedBox(
              width: 52,
              child: move == null
                  ? const SizedBox.shrink()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                          Text(
                              Data.format(
                                'battle_pp',
                                {'value': '${move.pp}/${move.move.pp}'},
                                'PP ${move.pp}/${move.move.pp}',
                              ),
                              style: Gb.text(size: 7.5)),
                          Text(move.move.type.label,
                              style: Gb.text(
                                  size: 7, color: move.move.type.color)),
                          Text(
                              Data.format(
                                'battle_pwr',
                                {'value': '${move.move.power}'},
                                'PWR ${move.move.power}',
                              ),
                              style: Gb.text(size: 7)),
                        ]),
            ),
            Expanded(
              child: b.player.moves.isEmpty
                  ? MenuRow(
                      label: Data.string('battle_effort', 'ESFORÇO'),
                      selected: true,
                      onTap: () => _tap(0))
                  : Column(children: [
                      for (var i = 0; i < b.player.moves.length; i++)
                        MenuRow(
                          label: b.player.moves[i].move.name,
                          selected: i == _cursor,
                          enabled: b.player.moves[i].pp > 0,
                          height: 9,
                          onTap: () => _tap(i),
                        ),
                    ]),
            ),
          ]),
        _Phase.bag => Row(children: [
            if (_bagSelected?.iconAsset != null) ...[
              PixelImage(_bagSelected!.iconAsset!, size: 18),
              const SizedBox(width: 3),
            ],
            Expanded(
              child: Text(_text.isNotEmpty ? _text : _bagDesc,
                  style: Gb.text(size: 8)),
            ),
            SizedBox(
              width: 100,
              child: Column(children: [
                for (var k = 0; k < _bagView.length; k++)
                  MenuRow(
                    label: _bagView[k].label,
                    selected: _cursor == _bagStart + k,
                    height: 9,
                    onTap: () => _tap(_bagStart + k),
                  ),
              ]),
            ),
          ]),
        _Phase.forget => Row(children: [
            Expanded(child: _dialogue(_text, cols: 10)),
            SizedBox(
              width: 86,
              child: Column(children: [
                for (var i = 0; i < b.player.moves.length; i++)
                  MenuRow(
                    label: b.player.moves[i].move.name,
                    selected: i == _cursor,
                    height: 7,
                    onTap: () => _tap(i),
                  ),
                MenuRow(
                  label: Data.string('battle_not_learn', 'NÃO APRENDER'),
                  selected: _cursor == b.player.moves.length,
                  height: 7,
                  onTap: () => _tap(b.player.moves.length),
                ),
              ]),
            ),
          ]),
        _ => _dialogue(_text, cols: 24, arrow: _arrowOn),
      },
    );
  }

  Widget _dialogue(String text, {required int cols, bool arrow = false}) {
    final lines = _wrapLines(text, cols, 2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final line in lines) PixelText(line, scale: 0.9),
        if (arrow)
          Align(
            alignment: Alignment.bottomRight,
            child: _arrowOn
                ? const FxSpriteView(
                    name: 'hud_arrow_down_a', width: 6, height: 6)
                : const FxSpriteView(
                    name: 'hud_arrow_down_b', width: 6, height: 6),
          ),
      ],
    );
  }

  List<String> _wrapLines(String text, int cols, int maxLines) {
    final words = text.trim().split(RegExp(r'\s+'));
    final lines = <String>[];
    var line = '';
    for (final word in words) {
      if (word.isEmpty) continue;
      final candidate = line.isEmpty ? word : '$line $word';
      if (candidate.length <= cols) {
        line = candidate;
      } else {
        if (line.isNotEmpty) lines.add(line);
        line = word.length > cols ? word.substring(0, cols) : word;
        if (lines.length == maxLines) break;
      }
    }
    if (line.isNotEmpty && lines.length < maxLines) lines.add(line);
    return lines;
  }

  Widget _teamPanel() {
    return HudBox(
      padding: const EdgeInsets.all(3),
      child: Column(children: [
        for (var i = 0; i < b.playerTeam.length; i++) _teamRow(i),
      ]),
    );
  }

  Widget _teamRow(int i) {
    final c = b.playerTeam[i];
    final sel = i == _cursor;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _tap(i),
      child: Container(
        height: 14,
        color: sel ? Gb.shade : null,
        child: Row(children: [
          SizedBox(
              width: 8,
              child: sel ? const HudCursor(size: 8) : const SizedBox.shrink()),
          PixelImage(c.species.frontAsset, size: 13),
          const SizedBox(width: 3),
          Expanded(
            child: PixelText(
              creatureLine(c),
              scale: 0.9,
              color: c.fainted ? Gb.mid : Gb.ink,
              maxWidth: 78,
            ),
          ),
          HudBar(fraction: c.hp / c.maxHp, width: 28, height: 6),
          const SizedBox(width: 3),
          SizedBox(
            width: 30,
            child: PixelText(
              '${c.hp}/${c.maxHp}',
              scale: 0.8,
              maxWidth: 30,
              color: c.fainted ? Gb.mid : Gb.ink,
            ),
          ),
        ]),
      ),
    );
  }
}

class _BottomClip extends CustomClipper<Rect> {
  const _BottomClip(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width, size.height * fraction);

  @override
  bool shouldReclip(covariant _BottomClip old) => old.fraction != fraction;
}

/// Alterna o cursor ▼ a cada 30 frames (0,5 s a 60 Hz).
class _Blink extends FrameClockListener {
  _Blink(this.onToggle);
  final void Function() onToggle;
  int _frame = 0;

  @override
  void onClockFrame(int frame) {
    if (++_frame % 30 == 0) onToggle();
  }

  @override
  void onClockSkip() {}

  @override
  void onClockCancel() {}
}
