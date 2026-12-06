/// Tela de batalha: reproduz os eventos do [Battle] com animações
/// (entrada, investidas, efeitos por tipo, captura com arco/estrelas,
/// desmaio, evolução) e oferece o menu de ações.
library;

import 'dart:math';
import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/battle.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/input.dart';
import 'fx/atlas.dart';
import 'fx/frame_clock.dart';
import 'fx/fx_layer.dart';
import 'fx/move_fx.dart';
import 'fx/timeline.dart';
import 'fx/timings.dart';
import 'gb.dart';

enum _Phase { busy, main, moves, bag, team, forced, bagTarget }

class _Disp {
  String name = '';
  int level = 1;
  double hp = 0;
  int maxHp = 1;
  String species = '';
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

/// Varredura de entrada/saída: 8 faixas horizontais fecham ou abrem a cena.
class _WipePainter extends CustomPainter {
  final double t; // 0 = cena visível, 1 = tela preta
  _WipePainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black;
    const rows = 8;
    final rowH = size.height / rows;
    for (var i = 0; i < rows; i++) {
      final local = ((t - i * 0.06) / 0.6).clamp(0.0, 1.0);
      if (local <= 0) continue;
      canvas.drawRect(
        Rect.fromLTWH(0, i * rowH, size.width * local, rowH),
        paint,
      );
    }
    if (t >= 1) canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _WipePainter old) => old.t != t;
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
  String _text = '';
  bool _needSwitch = false;
  BattleResult? _pendingEnd;

  // Núcleo de animação por frames (60 FPS) e camada de efeitos.
  final FrameClock _clock = FrameClock();
  final FxLayerController _fx = FxLayerController();

  bool get _animations =>
      widget.ctrl.state.options['battleAnimations'] != false;

  // Transformações dos sprites.
  double _enemyDx = 0,
      _enemyDy = 0,
      _enemyRot = 0,
      _enemyOpacity = 1,
      _enemyScale = 1;
  double _enemyFlash = 0;
  double _playerDx = 0,
      _playerDy = 0,
      _playerRot = 0,
      _playerOpacity = 1,
      _playerScale = 1;
  double _playerFlash = 0;

  // Esfera.
  bool _ballVisible = false;
  double _ballX = 0, _ballY = 0, _ballRot = 0, _ballScale = 1;

  // Transição de entrada (1 = tela preta, 0 = cena visível).
  double _transition = 1;

  // Treinador adversário (entra antes de enviar a criatura).
  bool _trainerVisible = false;
  String _trainerSprite = '';
  double _trainerDx = 0, _trainerDy = 0, _trainerOpacity = 1;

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

  // Animação do golpe (partículas por tipo).
  MoveFxSpec? _moveSpec;
  double _moveT = 0;
  Offset _moveFrom = Offset.zero;
  Offset _moveTo = Offset.zero;

  Battle get b => widget.battle;

  @override
  void initState() {
    super.initState();
    widget.ctrl.input.push(_onBtn);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _introTransition();
      if (mounted) _play(b.start());
    });
  }

  @override
  void dispose() {
    widget.ctrl.input.remove(_onBtn);
    _clock.dispose();
    _fx.dispose();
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
    // A cena começa coberta e é revelada por uma varredura em 8 faixas.
    if (mounted) setState(() => _transition = 1);
    await _wait(6);
    await _animateFrames(
      FxTimings.introWipe,
      (t) => _transition = 1 - t,
      decorative: true,
    );
    if (!mounted) return;
    setState(() => _transition = 0);
    _fx.flash(frames: FxTimings.introFlash, maxAlpha: 0.85);
    await _wait(FxTimings.introFlash);
  }

  Future<void> _trainerEnter(String sprite) async {
    if (sprite.isEmpty || FxAtlas.maybe(sprite) == null) return;
    setState(() {
      _trainerSprite = sprite;
      _trainerVisible = true;
      _trainerDx = 90;
      _trainerDy = 0;
      _trainerOpacity = 0;
    });
    await _animateFrames(FxTimings.trainerSlide, (t) {
      final e = 1 - pow(1 - t, 3).toDouble();
      _trainerDx = 90 * (1 - e);
      _trainerOpacity = e;
      _trainerDy = -4 * sin(pi * t);
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _trainerDx = 0;
      _trainerDy = 0;
      _trainerOpacity = 1;
    });
  }

  Future<void> _trainerExit() async {
    if (!_trainerVisible) return;
    await _animateFrames(FxTimings.trainerExit, (t) {
      _trainerDx = 70 * t;
      _trainerOpacity = 1 - t;
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _trainerVisible = false;
      _trainerDx = 0;
      _trainerOpacity = 1;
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
    await _animateFrames(FxTimings.materialize, (t) {
      final e = 1 - pow(1 - t, 3).toDouble();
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
      _enemyScale = _playerScale = 1;
      _enemyOpacity = _playerOpacity = 1;
      _enemyDy = _playerDy = 0;
      _enemyFlash = _playerFlash = 0;
    });

    // A barra de HP enche depois que a criatura termina de se materializar.
    final hpFull = d.hp;
    setState(() => d.hp = 0);
    await _animateFrames(
      FxTimings.hpDrain,
      (t) => d.hp = hpFull * t,
      decorative: true,
    );
    if (!mounted) return;
    setState(() => d.hp = hpFull);
  }

  /// Recolhe a criatura para a esfera (tom vermelho + encolhimento).
  Future<void> _recallBeam(Side side) async {
    final d = _disp(side);
    if (!d.visible) return;
    final enemy = side == Side.enemy;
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
    setState(() {
      d.visible = false;
      _enemyRecall = _playerRecall = 0;
      _enemyScale = _playerScale = 1;
      _enemyOpacity = _playerOpacity = 1;
      _enemyDy = _playerDy = 0;
    });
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

  Future<void> _attackFx(BattleEvent e) async {
    final side = e.side ?? Side.player;
    final power = e.value;
    final spec = moveFxFor(
      e.anim,
      e.moveType ?? ElementType.normal,
      power: power,
      self: e.self,
      drain: e.drain,
    );
    final attacker =
        side == Side.player ? const Offset(38, 64) : const Offset(124, 34);
    final defender =
        side == Side.player ? const Offset(124, 34) : const Offset(38, 64);
    final from = e.self ? attacker : (e.drain ? defender : attacker);
    final to = e.self ? attacker : (e.drain ? attacker : defender);

    if (_animations) {
      if (power > 0 && !e.self) {
        _fx.shake(
          ampX: power >= 60 ? 3 : 1.5,
          frames: power >= 60
              ? FxTimings.screenShakeStrong
              : FxTimings.screenShakeShort,
        );
      }
      if (e.self) _fx.flash(color: spec.color, frames: 7, maxAlpha: 0.20);
    }

    var impact = false;
    setState(() {
      _moveSpec = spec;
      _moveT = 0;
      _moveFrom = from;
      _moveTo = to;
    });
    await _animateFrames(spec.frames, (t) {
      _moveT = t;
      if (!impact && t >= spec.impactAt) {
        impact = true;
        if (_animations) {
          if (spec.tintAmount > 0) {
            _fx.tint(spec.color, frames: 10, amount: spec.tintAmount);
          }
          if (spec.flashAlpha > 0) {
            _fx.flash(color: spec.color, frames: 7, maxAlpha: spec.flashAlpha);
          }
        }
      }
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
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _moveSpec = null;
      _moveT = 0;
      _playerDx = _playerDy = _enemyDx = _enemyDy = 0;
    });
  }

  Future<void> _hitFlash(BattleEvent e) async {
    final side = e.side ?? Side.enemy;
    final damage = e.value > 0;
    await _animateFrames(FxTimings.hitFlash, (t) {
      final k = sin(pi * t);
      final blink = (t * FxTimings.hitBlinks * 2).floor().isEven ? 0.9 : 0.0;
      if (side == Side.enemy) {
        if (damage) {
          _enemyFlash = blink;
          _enemyDx = t < 0.5 ? 2 : -2;
        } else {
          _enemyScale = 1 + 0.10 * k;
        }
      } else {
        if (damage) {
          _playerFlash = blink;
          _playerDx = t < 0.5 ? 2 : -2;
        } else {
          _playerScale = 1 + 0.10 * k;
        }
      }
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _enemyFlash = _playerFlash = 0;
      _enemyDx = _playerDx = 0;
      _enemyScale = _playerScale = 1;
    });
  }

  Future<void> _fall(Side side) async {
    await _animateFrames(FxTimings.faintFall, (t) {
      if (side == Side.enemy) {
        _enemyDy = 48 * t;
        _enemyRot = 0.7 * t;
        _enemyOpacity = 1 - t;
      } else {
        _playerDy = 48 * t;
        _playerRot = -0.7 * t;
        _playerOpacity = 1 - t;
      }
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _disp(side).visible = false;
      _enemyDy = _playerDy = 0;
      _enemyRot = _playerRot = 0;
      _enemyOpacity = _playerOpacity = 1;
    });
  }

  Future<void> _evolveFx() async {
    await _animateFrames(FxTimings.evolveFx, (t) {
      final k = sin(pi * t);
      _playerFlash = k;
      _playerScale = 1 + 0.30 * k;
      if (t > 0.4) {
        _fxActive = true;
        _fxCenter = const Offset(38, 64);
        _fxColor = const Color(0xFFFFF070);
        _fxCount = 10;
        _fxT = t;
      }
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _playerFlash = 0;
      _playerScale = 1;
      _fxActive = false;
    });
  }

  // ------------------------------------------------------------ esfera
  Future<void> _throwBall() async {
    setState(() {
      _ballVisible = true;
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
      if (t > 0.7) _pe.visible = false;
    }, decorative: true);
    if (!mounted) return;
    setState(() {
      _ballX = 124;
      _ballY = 34;
      _ballRot = 0;
    });
  }

  Future<void> _shakeBall(BattleEvent e) async {
    for (var i = 0; i < e.value; i++) {
      await _animateFrames(FxTimings.shakeBall, (t) {
        _ballRot = sin(t * pi * 2) * 0.5;
        _ballScale = 1 + 0.12 * sin(t * pi);
      }, decorative: true);
      if (!mounted) return;
      setState(() {
        _ballRot = 0;
        _ballScale = 1;
      });
      // "Clique" da Esfera.
      await _burst(Offset(_ballX, _ballY), Colors.white, count: 5, frames: 9);
      await _wait(4);
    }
  }

  Future<void> _ballBreak() async {
    setState(() {
      _ballVisible = false;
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
        _text = 'Escolha a próxima criatura.';
      });
      return;
    }
    setState(() {
      _phase = _Phase.main;
      _cursor = 0;
      _text = 'O que ${b.player.name} vai fazer?';
    });
  }

  _Disp _disp(Side? s) => s == Side.player ? _pp : _pe;

  Future<void> _apply(BattleEvent e) async {
    switch (e.kind) {
      case EvKind.msg:
        await _say(e.text);
      case EvKind.useMove:
        AudioService.instance
            .sfx(e.value > 0 ? 'sfx_attack.wav' : 'sfx_status.wav');
        await _attackFx(e);
      case EvKind.hp:
        if (e.value > 0) AudioService.instance.sfx('sfx_hit.wav');
        await _hitFlash(e);
        await _animateHp(e);
      case EvKind.crit:
        AudioService.instance.sfx('sfx_crit.wav');
        break;
      case EvKind.miss:
        break;
      case EvKind.statusChange:
        setState(() => _disp(e.side).status = e.status);
        if (e.status != Status.none) {
          AudioService.instance.sfx('sfx_status.wav');
          await _burst(
            e.side == Side.player
                ? const Offset(38, 64)
                : const Offset(124, 34),
            const Color(0xFFC04070),
            count: 6,
            frames: 16,
          );
        }
      case EvKind.statChange:
        break;
      case EvKind.faint:
        AudioService.instance.sfx('sfx_faint.wav');
        await _fall(e.side ?? Side.enemy);
      case EvKind.trainerIn:
        await _trainerEnter(e.sprite);
      case EvKind.recall:
        await _recallBeam(e.side ?? Side.player);
      case EvKind.sendOut:
        final d = _disp(e.side);
        setState(() {
          d
            ..name = e.name
            ..level = e.level
            ..species = e.species
            ..hp = e.hp.toDouble()
            ..maxHp = e.maxHp
            ..xp = e.value
            ..status = e.status
            ..visible = false;
        });
        await _sendOut(e.side ?? Side.player);
      case EvKind.xp:
        setState(() => _pp.xp = e.value);
        await _wait(FxTimings.mediumPause);
      case EvKind.levelUp:
        final evolved = _pp.species.isNotEmpty && e.species != _pp.species;
        AudioService.instance
            .sfx(evolved ? 'sfx_evolve.wav' : 'sfx_levelup.wav');
        if (evolved) await _evolveFx();
        if (!mounted) return;
        setState(() {
          _pp
            ..name = e.name
            ..level = e.level
            ..species = e.species
            ..hp = e.hp.toDouble()
            ..maxHp = e.maxHp
            ..xp = e.value
            ..status = e.status;
        });
        await _wait(FxTimings.longPause);
      case EvKind.shake:
        AudioService.instance.sfx('sfx_shake.wav');
        await _shakeBall(e);
      case EvKind.ballThrow:
        AudioService.instance.sfx('sfx_throw.wav');
        await _throwBall();
      case EvKind.ballBreak:
        AudioService.instance.sfx('sfx_fail.wav');
        await _ballBreak();
      case EvKind.caught:
        AudioService.instance.sfx('sfx_capture.wav');
        await _captureSuccess();
      case EvKind.needSwitch:
        _needSwitch = true;
      case EvKind.end:
        _pendingEnd = e.result;
    }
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
        FxTimings.hpDrain, (t) => d.hp = start + (target - start) * t);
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
        AudioService.instance.sfx('sfx_move.wav');
      } else if (btn == Btn.a) {
        AudioService.instance.sfx('sfx_select.wav');
      }
    }
    switch (_phase) {
      case _Phase.busy:
        if (btn == Btn.a || btn == Btn.b) _clock.skip();
      case _Phase.main:
        _grid(btn, 4);
        if (btn == Btn.a) _selectMain();
      case _Phase.moves:
        _grid(btn, max(1, b.player.moves.length));
        if (btn == Btn.b) _toMain();
        if (btn == Btn.a) _selectMove();
      case _Phase.bag:
        _list(btn, 3);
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
        _text = 'O que ${b.player.name} vai fazer?';
      });

  String get _bagDesc => switch (_cursor) {
        0 => 'Poção: cura 20 PS de uma criatura.',
        1 => 'Esfera: tenta capturar uma criatura selvagem.',
        _ => 'Voltar ao menu.',
      };

  void _selectMain() {
    switch (_cursor) {
      case 0:
        setState(() {
          _phase = _Phase.moves;
          _cursor = 0;
        });
      case 1:
        setState(() {
          _phase = _Phase.bag;
          _cursor = 0;
          _text = '';
        });
      case 2:
        setState(() {
          _phase = _Phase.team;
          _cursor = b.playerIdx;
          _text = 'Escolha uma criatura.';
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
      setState(() => _text = 'Sem PP para esse golpe!');
      return;
    }
    _play(b.fight(_cursor));
  }

  void _selectBag() {
    switch (_cursor) {
      case 0:
        if (b.state.itemCount('potion') <= 0) {
          setState(() => _text = 'Você não tem Poções!');
          return;
        }
        setState(() {
          _phase = _Phase.bagTarget;
          _cursor = b.playerIdx;
          _text = 'Usar Poção em quem?';
        });
      case 1:
        _play(b.useBall());
      case 2:
        _toMain();
    }
  }

  void _selectTeam() {
    final i = _cursor;
    if (i < 0 || i >= b.playerTeam.length) return;
    final c = b.playerTeam[i];
    if (_phase == _Phase.bagTarget) {
      _play(b.usePotion(i));
      return;
    }
    if (c.fainted) {
      setState(() => _text = '${c.name} está sem energia!');
      return;
    }
    if (i == b.playerIdx) {
      setState(() => _text = '${c.name} já está em batalha!');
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
    return GbScaled(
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
                'assets/images/battle_bg.png',
                width: Gb.screenW,
                height: 98,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.none,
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
              Positioned(
                left: 88 + _trainerDx,
                top: 4 + _trainerDy,
                width: 56,
                height: 56,
                child: Opacity(
                  opacity: _trainerOpacity.clamp(0.0, 1.0),
                  child: FxSpriteView(
                    name: _trainerSprite,
                    width: 56,
                    height: 56,
                  ),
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
                    child: const PixelImage('assets/images/ball.png', size: 24),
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
                  child: CustomPaint(painter: _WipePainter(_transition)),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  Widget _creatureSprite(_Disp d, {required bool enemy}) {
    if (!d.visible || d.species.isEmpty) return const SizedBox.shrink();
    final sp = Data.species[d.species];
    if (sp == null) return const SizedBox.shrink();
    Widget img = PixelImage(enemy ? sp.frontAsset : sp.backAsset, size: 64);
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
    final opacity = enemy ? _enemyOpacity : _playerOpacity;
    return Transform.rotate(
      angle: rot,
      child: Transform.scale(
        scale: scale,
        child: Opacity(opacity: opacity.clamp(0.0, 1.0), child: img),
      ),
    );
  }

  Widget _infoBox(_Disp d, {required bool player}) {
    if (d.species.isEmpty) return const SizedBox.shrink();
    return GbBox(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Flexible(
                  child: Text(d.name.toUpperCase(),
                      maxLines: 1, style: Gb.text(size: 7.5))),
              Text('Nv${d.level}', style: Gb.text(size: 7.5)),
            ]),
            if (d.status != Status.none)
              Text(d.status.short,
                  style: Gb.text(size: 6, color: const Color(0xFFC04070))),
            const SizedBox(height: 1),
            HpBar(
                fraction: d.maxHp == 0 ? 0 : d.hp / d.maxHp,
                width: player ? 60 : 56),
            if (player) ...[
              Text('${d.hp.round()}/${d.maxHp}', style: Gb.text(size: 7)),
              XpBar(percent: d.xp, width: 60),
            ],
          ]),
    );
  }

  Widget _bottom() {
    final move = (_phase == _Phase.moves && _cursor < b.player.moves.length)
        ? b.player.moves[_cursor]
        : null;
    return GbBox(
      padding: const EdgeInsets.all(4),
      child: switch (_phase) {
        _Phase.main => Row(children: [
            Expanded(child: Text(_text, style: Gb.text(size: 8))),
            SizedBox(
              width: 74,
              child: Wrap(children: [
                for (var i = 0; i < 4; i++)
                  SizedBox(
                    width: 37,
                    child: MenuRow(
                      label: const ['LUTAR', 'MOCHILA', 'CRIATURA', 'FUGIR'][i],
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
                          Text('PP ${move.pp}/${move.move.pp}',
                              style: Gb.text(size: 7.5)),
                          Text(move.move.type.label,
                              style: Gb.text(
                                  size: 7, color: move.move.type.color)),
                          Text('PWR ${move.move.power}',
                              style: Gb.text(size: 7)),
                        ]),
            ),
            Expanded(
              child: b.player.moves.isEmpty
                  ? MenuRow(
                      label: 'ESFORÇO', selected: true, onTap: () => _tap(0))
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
            Expanded(
              child: Text(_text.isNotEmpty ? _text : _bagDesc,
                  style: Gb.text(size: 8)),
            ),
            SizedBox(
              width: 88,
              child: Column(children: [
                MenuRow(
                    label: 'POÇÃO x${b.state.itemCount('potion')}',
                    selected: _cursor == 0,
                    height: 12,
                    onTap: () => _tap(0)),
                MenuRow(
                    label: 'ESFERA x${b.state.itemCount('ball')}',
                    selected: _cursor == 1,
                    height: 12,
                    onTap: () => _tap(1)),
                MenuRow(
                    label: 'VOLTAR',
                    selected: _cursor == 2,
                    height: 12,
                    onTap: () => _tap(2)),
              ]),
            ),
          ]),
        _ => Text(_text, style: Gb.text(size: 8.5)),
      },
    );
  }

  Widget _teamPanel() {
    return GbBox(
      color: Gb.bg,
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
              width: 8, child: Text(sel ? '»' : '', style: Gb.text(size: 7))),
          PixelImage(c.species.frontAsset, size: 13),
          const SizedBox(width: 3),
          Expanded(
            child: Text(creatureLine(c),
                maxLines: 1,
                style: Gb.text(size: 7.5, color: c.fainted ? Gb.mid : Gb.ink)),
          ),
          HpBar(fraction: c.hp / c.maxHp, width: 28),
          const SizedBox(width: 3),
          SizedBox(
            width: 30,
            child: Text('${c.hp}/${c.maxHp}',
                textAlign: TextAlign.right, style: Gb.text(size: 6.5)),
          ),
        ]),
      ),
    );
  }
}
