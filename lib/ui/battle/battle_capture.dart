part of '../battle_overlay.dart';

extension _BattleCapture on _BattleOverlayState {
  bool get _faithfulCapture =>
      _animations && Gen1BattleAnims.isLoaded && Gen1BattleAnims.hasAux;

  String get _tossAux {
    final kind = Data.items[b.ballUsed]?.ballKind;
    if (kind == 'great') return 'GREATTOSS_ANIM';
    if (kind == 'ultra' || kind == 'safari' || kind == 'master') {
      return 'ULTRATOSS_ANIM';
    }
    return 'TOSS_ANIM';
  }

  /// Centro do OAM da Pokébola em `SUBANIM_0_BALL_SHAKE_ENEMY`.
  Offset get _captureBallPos => Offset(
        (120 - 8) * _layout.width / 160,
        (56 - 16) * _layout.arenaHeight / 98,
      );

  /// Toca uma animação auxiliar do Red (Pokébola/captura).
  Future<void> _playAux(String name, {bool keep = false}) async {
    if (!_faithfulCapture) return;
    final frames = Gen1BattleAnims.compileAux(name);
    if (frames == null) return;
    for (final frame in frames) {
      if (!mounted) return;
      _setState(() => _gen1Frame = frame);
      final monAtoms =
          frame.atoms.where((atom) => atom.isMonEffect).toList(growable: false);
      if (monAtoms.isNotEmpty) {
        _setState(() {
          for (final atom in monAtoms) {
            _applyMonAtom(atom, true, 1);
          }
        });
      }
      await _animateFrames(frame.hold, (_) {});
    }
    if (!mounted) return;
    if (!keep) _setState(() => _gen1Frame = null);
  }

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

  String _ballSprite(String ballId) =>
      switch (Data.items[ballId]?.ballKind ?? 'poke') {
        'great' => 'sphere_great',
        'ultra' || 'safari' => 'sphere_ultra',
        'master' => 'sphere_master',
        _ => _typedSphere(Side.enemy),
      };

  Future<void> _throwBall() async {
    if (_faithfulCapture) {
      _setState(() {
        _ballVisible = false;
        _ballOpen = false;
        _ballRot = 0;
        _ballScale = 1;
        _ballSwing = 0;
        _gen1Frame = null;
        _resetMonFx();
      });
      await _playAux(_tossAux);
      return;
    }
    final from = _layout.playerEntry;
    final to = _layout.enemyCenter;
    final arc = 46 * _layout.arenaScale;
    _setState(() {
      _ballVisible = true;
      _ballBase = _ballSprite(b.ballUsed);
      _ballOpen = false;
      _ballSwing = 0;
      _ballFrame = 0;
      _ballX = from.dx;
      _ballY = from.dy;
      _ballRot = 0;
      _ballScale = 1;
      _pe.visible = false;
    });
    await _animateFrames(FxTimings.throwBall, (t) {
      _ballX = from.dx + (to.dx - from.dx) * t;
      _ballY = from.dy + (to.dy - from.dy) * t - arc * sin(pi * t);
      _ballRot = t * 6 * pi;
      _ballFrame = (t * 16).floor();
      if (t > 0.7) _pe.visible = false;
    }, decorative: true);
    if (!mounted) return;
    _setState(() {
      _ballX = to.dx;
      _ballY = to.dy;
      _ballRot = 0;
      _ballFrame = 0;
      _ballOpen = true;
    });
    AudioService.instance.sfx('sfx_ball_open');
  }

  Future<void> _shakeBall(BattleEvent e) async {
    if (_faithfulCapture) {
      _setState(() => _pe.visible = true);
      AudioService.instance.sfx('sfx_ball_open');
      await _playAux('POOF_ANIM');
      // Zero balanços (wPokeBallAnimData = $20): o Red toca só TOSS + POOF;
      // o mon nunca é escondido e não há sequência de quebra.
      if (e.value <= 0) return;
      await _playAux('HIDEPIC_ANIM');
      for (var i = 0; i < e.value; i++) {
        await _wait(FxTimings.ballPause);
        await _playAux('SHAKE_ANIM', keep: true);
        AudioService.instance.sfx('sfx_ball_click');
        unawaited(Haptics.light());
        await _burst(
          _captureBallPos,
          Colors.white,
          count: 5,
          frames: 9,
        );
      }
      return;
    }
    _setState(() => _ballOpen = false);
    for (var i = 0; i < e.value; i++) {
      await _animateFrames(FxTimings.shakeBall, (t) {
        _ballRot = sin(t * pi * 2) * 0.5;
        _ballScale = 1 + 0.12 * sin(t * pi);
        _ballSwing = sin(t * pi * 2) >= 0 ? 1 : -1;
      }, decorative: true);
      if (!mounted) return;
      _setState(() {
        _ballRot = 0;
        _ballScale = 1;
        _ballSwing = 0;
      });
      // "Clique" da Esfera após cada balanço.
      AudioService.instance.sfx('sfx_ball_click');
      unawaited(Haptics.light());
      await _burst(Offset(_ballX, _ballY), Colors.white, count: 5, frames: 9);
      await _wait(FxTimings.ballPause);
    }
  }

  Future<void> _ballBlocked() async {
    if (_faithfulCapture) {
      _setState(() {
        _pe.visible = true;
        _ballVisible = false;
        _gen1Frame = null;
      });
      await _playAux('BLOCKBALL_ANIM');
      if (!mounted) return;
      _setState(() => _gen1Frame = null);
      await _burst(
        _layout.captureBurst,
        const Color(0xFFE8C020),
        count: 6,
        frames: 12,
      );
      return;
    }
    // O treinador desvia a Esfera antes dela tocar a criatura.
    _setState(() {
      _pe.visible = true;
      _ballVisible = true;
      _ballOpen = false;
      _ballRot = 0;
      _ballScale = 1;
    });
    await _animateFrames(FxTimings.ballBreak + 6, (t) {
      final start = _layout.enemyCenter;
      final factor = _layout.arenaScale;
      _ballX = start.dx + (_layout.width + 10 - start.dx) * t;
      _ballY = start.dy - 34 * factor * sin(pi * t) + 44 * factor * t;
      _ballRot = t * 10 * pi;
      _ballScale = 1 - 0.35 * t;
    }, decorative: true);
    if (!mounted) return;
    _setState(() {
      _ballVisible = false;
      _ballRot = 0;
      _ballScale = 1;
    });
    await _burst(_layout.captureBurst, const Color(0xFFE8C020),
        count: 6, frames: 12);
  }

  Future<void> _ballBreak() async {
    if (_faithfulCapture) {
      _setState(() {
        _ballVisible = false;
        _ballOpen = false;
        _gen1Frame = null;
      });
      if (_enemyFxHidden) {
        await _playAux('POOF_ANIM');
        await _playAux('SHOWPIC_ANIM');
      }
      if (!mounted) return;
      _setState(() {
        _gen1Frame = null;
        _pe.visible = true;
        _enemyFxHidden = false;
        _enemyDx = 0;
        _enemyOpacity = 1;
      });
      return;
    }
    _setState(() {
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
    _setState(() {
      _enemyDx = 0;
      _enemyOpacity = 1;
    });
  }

  Future<void> _captureSuccess() async {
    await _animateFrames(
        FxTimings.captureSuccess, (t) => _ballScale = 1 + 0.20 * sin(pi * t),
        decorative: true);
    if (!mounted) return;
    _setState(() => _ballScale = 1);
    final center = _faithfulCapture ? _captureBallPos : Offset(_ballX, _ballY);
    await _burst(
      center,
      const Color(0xFFFFD838),
      count: 12,
      frames: 31,
    );
    await _burst(
      center,
      Colors.white,
      count: 8,
      frames: 20,
    );
    unawaited(Haptics.light());
  }

  // ------------------------------------------------------------ reprodução
}
