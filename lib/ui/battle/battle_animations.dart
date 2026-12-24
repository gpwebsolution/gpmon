part of '../battle_overlay.dart';

extension _BattleAnimations on _BattleOverlayState {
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
    _setState(() {
      _disp(side).visible = false;
      _enemySink = _playerSink = 0;
    });
  }

  // Animação de evolução: pisca sprite, escurece e cresce.
  Future<bool> _evolveFx(String oldSpecies, String newSpecies) async {
    if (!_animations) return true;
    _setState(() {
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
    _setState(() {
      _evolving = false;
      _evolveTick = 0;
      _playerScale = 1;
    });
    return !cancelled;
  }

  // ------------------------------------------------------------ esfera

  // Atualiza nível e HP; toca jingle ou evolução.
  Future<void> _levelUp(BattleEvent e) async {
    final evolved = _pp.species.isNotEmpty && e.species != _pp.species;
    if (evolved) {
      final oldSpecies = _pp.species;
      final oldName = _pp.name;
      final jingle = AudioService.instance.sfx('sfx_evolve', priority: 85);
      final ok = await _evolveFx(oldSpecies, e.species);
      await jingle;
      if (!mounted) return;
      _setState(() {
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
      _setState(() {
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

  // Desvia o sprite lateralmente quando o golpe erra.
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
    _setState(() => _enemyDx = _playerDx = 0);
  }

  // Escolhe som e texto conforme a eficácia do golpe.
  Future<void> _effectiveness(BattleEvent e) async {
    final mult = e.multiplier;
    String? text;
    var sfx = 'sfx_hit_normal';
    if (mult > 1) {
      sfx = 'sfx_hit_super';
      text = Data.string('battle_super', 'Foi super eficaz!');
    } else if (mult > 0 && mult < 1) {
      sfx = 'sfx_hit_weak';
      text = Data.string('battle_not_very', 'Não foi muito eficaz...');
    } else if (mult <= 0) {
      sfx = 'sfx_hit_weak';
    }
    AudioService.instance.sfx(sfx, priority: 80);
    if (text != null) await _say(text);
  }

  String _statusSfx(Status s) => switch (s) {
        Status.poison || Status.toxic => 'sfx_status_poison',
        Status.burn => 'sfx_status_burn',
        Status.paralysis => 'sfx_status_paralysis',
        Status.sleep => 'sfx_status_sleep',
        Status.freeze => 'sfx_status_freeze',
        Status.none => 'sfx_status',
      };

  Offset _centerOf(Side? side) => _layout.centerOf(side == Side.player);

  // Aplica flash, tinta e partículas do status recebido.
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
    _setState(() {
      _statusFxActive = true;
      _statusFxT = 0;
      _statusFxCenter = _centerOf(side);
      _statusFxProfile = profile;
    });
    await _animateFrames(frames, (t) => _statusFxT = t, decorative: true);
    if (!mounted) return;
    _setState(() => _statusFxActive = false);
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
    _setState(() {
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
      if (mounted) _setState(() => _enemyDx = _playerDx = 0);
    }
    await _runStatusFx(side, profile, 14);
  }

  Future<void> _statAnimation(Side side, bool up) async {
    if (!_animations) return;
    final color = up ? const Color(0xFF60C8D8) : const Color(0xFFC04070);
    _setState(() {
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
    _setState(() {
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
    if (mounted) _setState(() => _enemyDx = _playerDx = 0);
  }

  Future<void> _healFx(BattleEvent e) async {
    if (!_animations) return;
    await _burst(_centerOf(e.side), const Color(0xFF70E070),
        count: 6, frames: 16);
  }

  /// Espera em frames (cancelável por [FrameClock.skip]).
  Future<void> _wait(int frames) async {
    if (!mounted || frames <= 0) return;
    await Timeline(_clock).add(wait(frames)).play();
  }

  // Anima a barra de HP do valor atual até o novo.
  Future<void> _animateHp(BattleEvent e) async {
    final d = _disp(e.side);
    final start = d.hp;
    final target = e.hp.toDouble();
    _setState(() => d.maxHp = e.maxHp);
    await _animateFrames(
      FxTimings.hpBarFrames(start.round(), target.round(), e.maxHp),
      (t) => d.hp = start + (target - start) * t,
    );
    if (!mounted) return;
    _setState(() => d.hp = target);
    await _wait(FxTimings.hpPause);
  }

  // ------------------------------------------------------------ entrada
}
