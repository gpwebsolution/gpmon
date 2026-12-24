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
    // Desenha partículas em círculo e brilho central.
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

/// Estilo da varredura de entrada, na ordem dos 8 bits do Red.
///
/// `BattleTransitions` (`engine/battle/battle_transitions.asm`) usa três bits:
/// treinador, inimigo ≥ 3 níveis acima e mapa de masmorra. O índice vira
/// [BattleWipeStyle.values] e cada estilo desenha uma das animações originais
/// (círculos, espiral, listras, encolhimento e divisão).
enum BattleWipeStyle {
  doubleCircle,
  spiralInward,
  circle,
  spiralOutward,
  horizontalStripes,
  shrink,
  verticalStripes,
  split,
}

/// Escolhe a varredura com os três bits de `BattleTransitions`.
BattleWipeStyle wipeStyleFor({
  required bool isTrainer,
  required bool enemyStronger,
  bool dungeon = false,
  // Parâmetros mantidos para compatibilidade com chamadas antigas.
  String trainerSprite = '',
  String trainerClass = '',
}) {
  final index =
      (isTrainer ? 1 : 0) | (enemyStronger ? 2 : 0) | (dungeon ? 4 : 0);
  return BattleWipeStyle.values[index];
}

/// Varredura de entrada/saída por contexto: faixas, colunas, diagonais ou íris.
class _WipePainter extends CustomPainter {
  final double t; // 0 = cena visível, 1 = tela preta
  final BattleWipeStyle style;
  final bool gb;
  _WipePainter(
    this.t,
    this.style, {
    this.gb = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = gb ? GbTones.darkest : Colors.black;
    if (t <= 0) return;
    switch (style) {
      case BattleWipeStyle.doubleCircle:
        _doubleCircle(canvas, size, paint);
      case BattleWipeStyle.spiralInward:
        _spiral(canvas, size, paint, outward: false);
      case BattleWipeStyle.circle:
        _circle(canvas, size, paint);
      case BattleWipeStyle.spiralOutward:
        _spiral(canvas, size, paint, outward: true);
      case BattleWipeStyle.horizontalStripes:
        _stripes(canvas, size, paint, vertical: false);
      case BattleWipeStyle.shrink:
        _shrink(canvas, size, paint);
      case BattleWipeStyle.verticalStripes:
        _stripes(canvas, size, paint, vertical: true);
      case BattleWipeStyle.split:
        _split(canvas, size, paint);
    }
    if (t >= 1) canvas.drawRect(Offset.zero & size, paint);
  }

  void _circle(Canvas canvas, Size size, Paint paint) {
    final maxR = sqrt(size.width * size.width + size.height * size.height) / 2;
    final r = maxR * t.clamp(0.0, 1.0);
    if (r > 0) canvas.drawCircle(size.center(Offset.zero), r, paint);
  }

  // Dois círculos concêntricos: disco central + anel externo.
  void _doubleCircle(Canvas canvas, Size size, Paint paint) {
    final maxR = sqrt(size.width * size.width + size.height * size.height) / 2;
    final r = maxR * t.clamp(0.0, 1.0);
    if (r <= 0) return;
    final rect = Offset.zero & size;
    canvas.saveLayer(rect, Paint());
    canvas.drawCircle(size.center(Offset.zero), r, paint);
    final hole = Paint()..blendMode = BlendMode.clear;
    canvas.drawCircle(size.center(Offset.zero), r * 0.58, hole);
    canvas.drawCircle(size.center(Offset.zero), r * 0.34, paint);
    canvas.restore();
  }

  // Espiral de Arquimedes; no Red ela abre para fora se o inimigo é mais forte.
  void _spiral(Canvas canvas, Size size, Paint paint, {required bool outward}) {
    final center = size.center(Offset.zero);
    final maxR = sqrt(size.width * size.width + size.height * size.height) / 2;
    final turns = 2.5;
    final steps = 96;
    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final p = i / steps;
      final r = maxR * p * (outward ? t : (1 - (1 - t) * (1 - p * 0.35)));
      final angle = p * turns * 2 * pi * (outward ? 1 : -1);
      final pt = center + Offset(cos(angle), sin(angle)) * r;
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = maxR * 0.22
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, paint);
    paint.style = PaintingStyle.fill;
  }

  // Faixas horizontais ou verticais revelam a cena.
  void _stripes(Canvas canvas, Size size, Paint paint,
      {required bool vertical}) {
    const count = 8;
    const step = 0.06;
    final span = (vertical ? size.width : size.height) / count;
    for (var i = 0; i < count; i++) {
      final local = ((t - i * step) / 0.6).clamp(0.0, 1.0);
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
  }

  // Moldura preta que encolhe para o centro.
  void _shrink(Canvas canvas, Size size, Paint paint) {
    final inner = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width * (1 - t.clamp(0.0, 1.0)),
      height: size.height * (1 - t.clamp(0.0, 1.0)),
    );
    final frame = Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      Path()..addRect(inner),
    );
    canvas.drawPath(frame, paint);
  }

  // Duas metades que se juntam no centro.
  void _split(Canvas canvas, Size size, Paint paint) {
    final k = t.clamp(0.0, 1.0);
    canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height / 2 * k), paint);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - size.height / 2 * k, size.width,
          size.height / 2 * k),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _WipePainter old) =>
      old.t != t || old.style != style || old.gb != gb;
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
            if (!mounted) return;
            apply(t);
            _markFrame();
          },
        ))
        .play();
  }

  // Cria explosão de partículas coloridas ao redor do ponto.
  Future<void> _burst(Offset center, Color color,
      {int count = 8, int frames = FxTimings.burst}) async {
    if (!mounted) return;
    if (!_animations) return;
    _setState(() {
      _fxActive = true;
      _fxCenter = center;
      _fxColor = _c(color);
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
    return MoveAnim.fromSpec(e.moveId, spec);
  }

  // Executa som, tremor, flash e outras ações do átomo.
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
      case 'showEnemy':
        _setState(() => _pe.visible = true);
      case 'hideEnemy':
        _setState(() => _pe.visible = false);
    }
  }

  /// Aplica um efeito especial de mon (`Animation*MonPic`) em [t] (0..1).
  ///
  /// O Red desenha o mon de quem ataca em coordenadas próprias; quando a
  /// variante é `*_ENEMY_MON_*` (`CallWithTurnFlipped`), o alvo é o defensor.
  /// O jogador ocupa a esquerda e o inimigo a direita: por isso o sentido do
  /// deslize/investida depende do lado.
  void _applyMonAtom(Gen1Atom atom, bool playerAttacking, double t) {
    final isPlayer = atom.target == Gen1MonTarget.defender
        ? !playerAttacking
        : playerAttacking;
    final offDir = isPlayer ? -1.0 : 1.0; // para fora da arena
    final toward = isPlayer ? 1.0 : -1.0; // em direção ao oponente
    final k = t.clamp(0.0, 1.0);

    void setDx(double v) {
      if (isPlayer) {
        _playerFxDx = v;
      } else {
        _enemyFxDx = v;
      }
    }

    void setDy(double v) {
      if (isPlayer) {
        _playerFxDy = v;
      } else {
        _enemyFxDy = v;
      }
    }

    void setScale(double v) {
      if (isPlayer) {
        _playerFxScale = v;
      } else {
        _enemyFxScale = v;
      }
    }

    void setSquish(double v) {
      if (isPlayer) {
        _playerSquishX = v;
      } else {
        _enemySquishX = v;
      }
    }

    void setHidden(bool v) {
      if (isPlayer) {
        _playerFxHidden = v;
      } else {
        _enemyFxHidden = v;
      }
    }

    void setFlash(double v) {
      if (isPlayer) {
        _playerFlash = v;
      } else {
        _enemyFlash = v;
      }
    }

    switch (atom.kind) {
      case 'monMoveHorizontally':
        setDx(toward * 14 * k);
      case 'monResetPosition':
        setDx(toward * 14 * (1 - k));
      case 'monSlideOff':
        setDx(offDir * 150 * k);
        if (k >= 1) setHidden(true);
      case 'monSlideHalfOff':
        setDx(offDir * 75 * k);
      case 'monSlideUp':
        setDy(-44 * k);
      case 'monSlideDown':
      case 'monSlideDownAndHide':
        setDy(96 * k);
        if (k >= 1) setHidden(true);
      case 'monSquish':
        setSquish((1 - k).clamp(0.0, 1.0));
        if (k >= 1) setHidden(true);
      case 'monMinimize':
        setScale(1 - 0.6 * k);
      case 'monBounce':
        // Splash: quica várias vezes sem sair do lugar.
        setDy(-12 * sin(pi * 5 * k).abs());
      case 'monTransform':
        // Troca de sprite: pulso de escala + clarão branco.
        setScale(1 + 0.14 * sin(pi * k));
        setFlash(sin(pi * k).abs());
      case 'monSubstitute':
        setScale(1 + 0.18 * sin(pi * k));
      case 'monShow':
        setHidden(false);
        setDx(0);
        setDy(0);
        setScale(1);
        setSquish(1);
        setFlash(0);
      case 'monHide':
        setHidden(true);
      case 'monBlink':
        final half = atom.frames > 0 ? atom.frames : 12;
        setHidden((k * half / 2).floor().isOdd);
      case 'monFlash':
        setFlash(sin(pi * k).abs());
      case 'monShakeEnemyHud':
        // O HUD do topo pertence sempre ao inimigo no Red.
        _enemyHudDx = sin(k * pi * 8) * 3;
    }
  }

  Gen1ParticleKind? _particleKindFor(String kind) => switch (kind) {
        'fxWaterDroplets' => Gen1ParticleKind.waterDroplets,
        'fxPetals' => Gen1ParticleKind.petals,
        'fxLeaves' => Gen1ParticleKind.leaves,
        'fxSpiralBalls' => Gen1ParticleKind.spiralBalls,
        'fxShootBalls' => Gen1ParticleKind.shootBalls,
        'fxShootManyBalls' => Gen1ParticleKind.shootManyBalls,
        _ => null,
      };

  /// Zera todo o estado visual dos efeitos de mon.
  void _resetMonFx() {
    _enemyFxDx = _enemyFxDy = _playerFxDx = _playerFxDy = 0;
    _enemyFxScale = _playerFxScale = 1;
    _enemySquishX = _playerSquishX = 1;
    _enemyFxHidden = _playerFxHidden = false;
    _enemyFlash = _playerFlash = 0;
    _enemyHudDx = 0;
  }

  // Escolhe animação fiel ou genérica e move o atacante.
  Future<void> _attackFx(BattleEvent e) async {
    final side = e.side ?? Side.player;
    final type = e.moveType ?? ElementType.normal;
    final anim = _animForEvent(e, type);
    final spec = anim.specFor(type);

    final faithful =
        Gen1BattleAnims.isLoaded ? Gen1BattleAnims.forMove(e.moveId) : null;
    if (faithful != null) {
      final frames = faithful.compile(playerAttacking: side == Side.player);
      // Golpes com sprites de tileset OU com qualquer efeito de tela/mon
      // (ex.: TACKLE, TRANSFORM, CONFUSION, SPLASH) usam o caminho fiel do Red.
      final hasVisuals = frames.any((frame) => frame.hasVisuals);
      if (hasVisuals) {
        await _gen1AttackFx(e, frames, spec);
        return;
      }
    }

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

    final attacker = _layout.centerOf(side == Side.player);
    final defender = _layout.centerOf(side != Side.player);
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
        _markFrame();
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

  /// Toca a animação fiel do Red (sequência de frame blocks dos tilesets).
  /// Captura a arena atual para a distorção por scanline de `SE_WAVY_SCREEN`.
  Future<void> _beginWavyScreen() async {
    if (!mounted || _wavyImage != null) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final boundary = _captureKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return;
    ui.Image image;
    try {
      image = await boundary.toImage(pixelRatio: 1);
    } catch (_) {
      return;
    }
    if (!mounted) {
      image.dispose();
      return;
    }
    _setState(() {
      _wavyImage = image;
      _wavyFrame = 0;
    });
  }

  void _clearWavy() {
    final image = _wavyImage;
    _wavyImage = null;
    _wavyFrame = 0;
    if (image != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => image.dispose());
    }
  }

  // Toca frames originais do Red com efeitos por quadro.
  Future<void> _gen1AttackFx(
    BattleEvent e,
    List<Gen1AnimFrame> frames,
    MoveFxSpec spec,
  ) async {
    final power = e.value;
    final playerAttacking = (e.side ?? Side.player) == Side.player;
    if (spec.sfx != null) {
      AudioService.instance.sfx(spec.sfx!);
    }
    if (!_animations) return;

    final attacker = _layout.centerOf(playerAttacking);
    final defender = _layout.centerOf(!playerAttacking);
    final from = e.self ? attacker : (e.drain ? defender : attacker);
    final to = e.self ? attacker : (e.drain ? attacker : defender);
    var impactDone = false;
    final total = frames.fold<int>(0, (sum, frame) => sum + frame.hold);
    var elapsed = 0;

    for (final frame in frames) {
      if (!mounted) return;
      _setState(() => _gen1Frame = frame);
      final monAtoms =
          frame.atoms.where((atom) => atom.isMonEffect).toList(growable: false);
      final particleAtoms = frame.atoms
          .where((atom) => atom.isParticleEffect)
          .toList(growable: false);
      final particleKind = particleAtoms.isEmpty
          ? null
          : _particleKindFor(particleAtoms.first.kind);
      final wavyAtoms = frame.atoms
          .where((atom) => atom.isWavyEffect)
          .toList(growable: false);
      if (particleKind != null) {
        _setState(() {
          _particleKind = particleKind;
          _particlePlayer = playerAttacking;
          _particleT = 0;
        });
      }
      for (final atom in frame.atoms) {
        if (atom.isMonEffect || atom.isParticleEffect || atom.isWavyEffect) {
          continue;
        }
        _applyAtom(
          MoveAnimAtom(
            kind: atom.kind,
            frame: 0,
            amount: atom.amount,
            frames: atom.frames,
            sfx: atom.sfx,
          ),
          spec,
        );
      }
      if (wavyAtoms.isNotEmpty) await _beginWavyScreen();
      final wavy = wavyAtoms.isNotEmpty && _wavyImage != null;
      if (monAtoms.isEmpty && particleKind == null && !wavy) {
        await _animateFrames(frame.hold, (_) {});
      } else {
        // Efeitos de mon/partícula/onda animam ao longo do tempo do quadro
        // (deslize, investida, squish, piscada, gotas, pétalas), persistindo
        // entre quadros quando necessário.
        final wavyFrames = wavy
            ? (wavyAtoms.first.frames > 0 ? wavyAtoms.first.frames : frame.hold)
            : 0;
        final wavyStart = _wavyFrame;
        await _animateFrames(frame.hold, (t) {
          for (final atom in monAtoms) {
            _applyMonAtom(atom, playerAttacking, t);
          }
          if (particleKind != null) _particleT = t;
          if (wavy) {
            final step = (t * wavyFrames).floor();
            _wavyFrame = (wavyStart + step).clamp(0, wavyFrames - 1);
          }
        });
      }
      if (!mounted) return;
      if (particleKind != null) {
        _setState(() => _particleKind = null);
      }
      elapsed += frame.hold;
      if (!impactDone &&
          (frame.atoms.any((a) => a.kind == 'flash' || a.kind == 'shake') ||
              elapsed >= total * 0.6)) {
        impactDone = true;
        _cameraImpact(power: power, self: e.self, from: from, to: to);
      }
    }
    if (!mounted) return;
    _setState(() {
      _gen1Frame = null;
      _particleKind = null;
      _resetMonFx();
      _clearWavy();
    });
  }

  // Aplica zoom e deslocamento de câmera no impacto.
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

  // Pisca ou pula o sprite atingido durante o dano.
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
