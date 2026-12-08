part of '../battle_overlay.dart';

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

extension _BattleEffects on _BattleOverlayState {
  /// Executa uma animação por frames. Se [decorative] e as animações de
  /// batalha estiverem desligadas, aplica apenas o estado final.
  Future<void> _animateFrames(
    int frames,
    void Function(double t) apply, {
    bool decorative = false,
  }) async {
    if (!mounted) return;
    if (frames <= 0 || (decorative && !_animations)) {
      _setState(() => apply(1));
      return;
    }
    await Timeline(_clock)
        .add(FxTracks.d(
          frames,
          from: 0,
          to: 1,
          onUpdate: (t) {
            if (mounted) _setState(() => apply(t));
          },
        ))
        .play();
  }

  Future<void> _burst(Offset center, Color color,
      {int count = 8, int frames = FxTimings.burst}) async {
    if (!mounted) return;
    if (!_animations) return;
    _setState(() {
      _fxActive = true;
      _fxCenter = center;
      _fxColor = color;
      _fxCount = count;
      _fxT = 0;
    });
    await _animateFrames(frames, (t) => _fxT = t, decorative: true);
    if (mounted) _setState(() => _fxActive = false);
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

    final attacker = BattleLayout.centerOf(side == Side.player);
    final defender = BattleLayout.centerOf(side != Side.player);
    final from = e.self ? attacker : (e.drain ? defender : attacker);
    final to = e.self ? attacker : (e.drain ? attacker : defender);
    final power = e.value;
    var impactCameraDone = false;

    _setState(() {
      _moveSpec = spec;
      _moveT = 0;
      _moveFrom = from;
      _moveTo = to;
    });

    await MoveAnimPlayer(anim).play(
      _clock,
      onUpdate: (t) {
        if (!mounted) return;
        _setState(() {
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
    _setState(() {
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
    _setState(() {
      _enemyHidden = _playerHidden = false;
      _enemyDx = _playerDx = 0;
      _enemyScale = _playerScale = 1;
    });
  }
}
