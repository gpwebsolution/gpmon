part of '../battle_overlay.dart';

class BattleOverlay extends StatefulWidget {
  final GameController ctrl;
  final Battle battle;
  const BattleOverlay({super.key, required this.ctrl, required this.battle});

  /// Quantas vezes o overlay inteiro foi reconstruído (testes de regressão).
  static int debugBuilds = 0;

  @override
  State<BattleOverlay> createState() => _BattleOverlayState();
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

extension _BattleScene on _BattleOverlayState {
  Battle get b => widget.battle;

  bool get _animations =>
      widget.ctrl.state.options['battleAnimations'] != false;

  BattleWipeStyle _styleFor(Battle battle) => wipeStyleFor(
        isTrainer: battle.isTrainer,
        enemyStronger: battle.enemy.level > battle.player.level,
        dungeon: isDungeonMap(battle.state.mapId),
      );

  Future<void> _introTransition() async {
    if (!_animations) {
      if (mounted) _setState(() => _transition = 0);
      return;
    }
    // A cena começa coberta e é revelada pela varredura escolhida no Red.
    final strong = b.enemy.level > b.player.level;
    if (mounted) _setState(() => _transition = 1);
    await _wait(6);
    await _animateFrames(
      FxTimings.introWipeFrames(strong),
      (t) => _transition = 1 - t,
      decorative: true,
    );
    if (!mounted) return;
    _setState(() => _transition = 0);
    _fx.flash(
      frames: FxTimings.introFlashFrames(strong),
      maxAlpha: strong ? 0.95 : 0.85,
    );
    await _wait(FxTimings.introFlashFrames(strong));
  }

  Future<void> _trainerEnter(String sprite) async {
    final portrait = b.trainerPortrait;
    final palette = b.trainerPalette;
    final hasFx = sprite.isNotEmpty && FxAtlas.maybe(sprite) != null;
    if (!hasFx && portrait.isEmpty) return;
    _setState(() {
      _trainerSprite = sprite;
      _trainerPortrait = portrait;
      _trainerPalette = palette;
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
    _setState(() {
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
    _setState(() {
      _trainerVisible = false;
      _trainerSprite = '';
      _trainerPortrait = '';
      _trainerPalette = null;
      _trainerDx = 0;
      _trainerOpacity = 1;
      _trainerReveal = 0;
    });
  }

  /// Envia a criatura com arremesso de esfera + materialização.
  Future<void> _sendOut(Side side) async {
    final enemy = side == Side.enemy;
    final d = _disp(side);
    final target = enemy ? _layout.enemyCenter : _layout.playerCenter;
    final start = enemy ? _layout.enemyEntry : _layout.playerEntry;

    if (!enemy) {
      _setState(() {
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
    _setState(() => d.visible = false);
    if (throwBall) {
      _setState(() {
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
      _setState(() {
        _ballVisible = false;
        _ballRot = 0;
        if (!enemy) _ptrainerVisible = false;
      });
      await _burst(target, Colors.white, count: 10, frames: FxTimings.burst);
      if (!mounted) return;
    }

    if (enemy && _trainerVisible) await _trainerExit();
    if (!mounted) return;

    _setState(() {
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
    _setState(() {
      _spawnT = 0;
      _enemyScale = _playerScale = 1;
      _enemyOpacity = _playerOpacity = 1;
      _enemyDy = _playerDy = 0;
      _enemyFlash = _playerFlash = 0;
    });

    // A barra de HP enche depois que a criatura termina de se materializar.
    final hpFull = d.hp;
    _setState(() => d.hp = 0);
    await _animateFrames(
      FxTimings.hpBarFrames(0, hpFull.round(), d.maxHp),
      (t) => d.hp = hpFull * t,
      decorative: true,
    );
    if (!mounted) return;
    _setState(() => d.hp = hpFull);
  }

  /// Recolhe a criatura para a esfera (feixe vermelho + encolhimento).
  Future<void> _recallBeam(Side side) async {
    final d = _disp(side);
    if (!d.visible) return;
    final enemy = side == Side.enemy;
    if (_animations) {
      _fx.tint(const Color(0xFFFF4030), frames: FxTimings.recall, amount: 0.16);
    }
    _setState(() {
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
    _setState(() {
      d.visible = false;
      _enemyRecall = _playerRecall = 0;
      _enemyScale = _playerScale = 1;
      _enemyOpacity = _playerOpacity = 1;
      _enemyDy = _playerDy = 0;
    });
    await _burst(center, const Color(0xFFFF4030), count: 5, frames: 12);
  }

  Widget _creatureSprite(_Disp d, {required bool enemy}) {
    if (!d.visible || d.species.isEmpty) return const SizedBox.shrink();
    if (identical(d, _pp) && _evolving) return const SizedBox.shrink();
    final sp = Data.species[d.species];
    if (sp == null) return const SizedBox.shrink();
    Widget img = CreatureSprite(
      asset: enemy ? sp.frontAsset : sp.backAsset,
      size:
          enemy ? BattleLayout.enemySpriteSize : BattleLayout.playerSpriteSize,
      palette: (d.shiny ? sp.shinyPalette : sp.palette) ?? sp.palette,
    );
    if (enemy && b.rareWild && _animations) {
      final reduced = FxLayerController.reduceFlashes;
      final on = reduced || (_animFrame.value % 36) < 10;
      final alpha = FxLayerController.limitFlash(on ? 0.95 : 0.0);
      if (alpha > 0.01) {
        img = Stack(
          alignment: Alignment.center,
          children: [
            img,
            CustomPaint(
              size: const Size(56, 56),
              painter: _RareSparklePainter(alpha),
            ),
          ],
        );
      }
    }
    final flash = FxLayerController.limitFlash(
      (enemy ? _enemyFlash : _playerFlash).clamp(0.0, 1.0),
    );
    if (flash > 0.01) {
      img = ColorFiltered(
        colorFilter: ColorFilter.mode(
          Colors.white.withValues(alpha: flash),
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
    final fxScale = enemy ? _enemyFxScale : _playerFxScale;
    final squishX = enemy ? _enemySquishX : _playerSquishX;
    final combined = scale * fxScale;
    var opacity = enemy ? _enemyOpacity : _playerOpacity;
    final hidden = enemy ? _enemyHidden : _playerHidden;
    final fxHidden = enemy ? _enemyFxHidden : _playerFxHidden;
    if (hidden || fxHidden) opacity = 0;
    final sink = enemy ? _enemySink : _playerSink;
    Widget out = Transform.rotate(
      angle: rot,
      child: Transform.scale(
        scaleX: combined * squishX,
        scaleY: combined,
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
      child: PixelImage(
        sp.backAsset,
        size: 64,
        palette: (_pp.shiny ? sp.shinyPalette : sp.palette) ?? sp.palette,
      ),
    );
  }

  /// Plataforma isolada ancorada nos pés do sprite (não faz parte do fundo).
  Widget _platform(BattleLayout layout, {required bool enemy}) {
    final r = layout.platformRect(!enemy);
    return Positioned(
      key: Key(enemy ? 'battle-platform-enemy' : 'battle-platform-player'),
      left: r.left,
      top: r.top,
      width: r.width,
      height: r.height,
      child: IgnorePointer(
        child: Image.asset(
          battlePlatformAsset(b.battleBg),
          fit: BoxFit.fill,
          filterQuality: FilterQuality.none,
          isAntiAlias: false,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}

/// Cintilar curto (4 estrelas 2×2) ao redor de um selvagem raro.
class _RareSparklePainter extends CustomPainter {
  const _RareSparklePainter(this.alpha);
  final double alpha;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..isAntiAlias = false
      ..color = const Color(0xFFFFF080).withValues(alpha: alpha);
    const pts = [
      [6.0, 6.0],
      [48.0, 10.0],
      [10.0, 46.0],
      [46.0, 44.0],
    ];
    for (final pt in pts) {
      canvas.drawRect(Rect.fromLTWH(pt[0], pt[1], 2, 2), p);
      canvas.drawRect(Rect.fromLTWH(pt[0] - 2, pt[1] + 2, 2, 2), p);
      canvas.drawRect(Rect.fromLTWH(pt[0] + 2, pt[1] + 2, 2, 2), p);
    }
  }

  @override
  bool shouldRepaint(covariant _RareSparklePainter old) => old.alpha != alpha;
}
