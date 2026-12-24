part of '../battle_overlay.dart';

extension _BattleEvents on _BattleOverlayState {
  // Executa uma sequência de eventos da batalha em ordem.
  Future<void> _play(List<BattleEvent> evs) async {
    if (!mounted) return;
    _setState(() => _phase = _Phase.busy);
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
      final optional = _optionalSwitch;
      _optionalSwitch = false;
      final first =
          optional ? b.playerIdx : b.playerTeam.indexWhere((c) => !c.fainted);
      _setState(() {
        _phase = _Phase.forced;
        _cursor = max(0, first);
        _text.value = optional
            ? Data.string('battle_offer_switch', 'Deseja trocar de POKéMON?')
            : Data.string(
                'battle_choose_next',
                'Escolha o próximo POKéMON.',
              );
      });
      return;
    }
    _setState(() {
      _phase = _Phase.main;
      _cursor = 0;
      _text.value = b.isSafari
          ? Data.string('battle_safari_prompt', 'O que fazer?')
          : b.isOldManTutorial
              ? Data.format(
                  'battle_what_do',
                  {'name': 'OLD MAN'},
                  'O que OLD MAN vai fazer?',
                )
              : Data.format(
                  'battle_what_do',
                  {'name': b.player.name},
                  'O que ${b.player.name} vai fazer?',
                );
    });
    if (b.isOldManTutorial) unawaited(_oldManTutorialAuto());
  }

  // Retorna os dados visuais do lado informado.
  _Disp _disp(Side? s) => s == Side.player ? _pp : _pe;

  // Reage a cada tipo de evento com som e animação.
  Future<void> _apply(BattleEvent e) async {
    switch (e.kind) {
      case EvKind.msg:
        await _say(e.text);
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
        _setState(() => _disp(e.side).status = e.status);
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
      // Envia a criatura, atualiza dados e toca o grito.
      case EvKind.sendOut:
        final d = _disp(e.side);
        _setState(() {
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
        await AudioService.instance.cry(e.species);
        if (e.side == Side.player) {
          if (d.hp > 0 && d.hp <= d.maxHp / 5) {
            await AudioService.instance.startLowHp();
          } else {
            await AudioService.instance.stopLowHp();
          }
        }
      case EvKind.xp:
        _setState(() => _pp.xp = e.value);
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
        AudioService.instance.sfx('sfx_faint_thud', priority: 72);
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
      case EvKind.offerSwitch:
        _optionalSwitch = true;
        _needSwitch = true;
      case EvKind.end:
        _pendingEnd = e.result;
        await AudioService.instance.stopLowHp();
    }
  }
}
