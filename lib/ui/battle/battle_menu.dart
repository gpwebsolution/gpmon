part of '../battle_overlay.dart';

// Estados possíveis dos menus da batalha.
enum _Phase { busy, main, moves, bag, team, forced, bagTarget, forget }

// Recorta a parte inferior do sprite durante o desmaio.
class _BottomClip extends CustomClipper<Rect> {
  const _BottomClip(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width, size.height * fraction);

  @override
  bool shouldReclip(covariant _BottomClip old) => old.fraction != fraction;
}

/// Linha de menu da batalha usando a fonte bitmap em escala inteira.
class _BattleMenuRow extends StatelessWidget {
  final String label;
  final bool selected;
  final bool enabled;
  final double height;
  final VoidCallback? onTap;

  const _BattleMenuRow({
    required this.label,
    required this.selected,
    this.enabled = true,
    this.height = 11,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Row(children: [
            SizedBox(
              width: 8,
              child: selected
                  ? const HudCursor(
                      key: Key('battle-menu-cursor'),
                      size: 8,
                    )
                  : null,
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: RedText(
                    label,
                    color: enabled ? Gb.ink : HudColors.muted,
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

extension _BattleMenu on _BattleOverlayState {
  /// Simula as teclas do tutorial (`DisplayBattleMenu` + `DisplayListMenuID`):
  /// 80 frames em LUTAR, 50 em MOCHILA, abre a lista fixa do Velho por mais
  /// 80 frames e arremessa a POKé BOLA automaticamente.
  Future<void> _oldManTutorialAuto() async {
    if (_oldManAutoStarted || !b.isOldManTutorial) return;
    _oldManAutoStarted = true;
    await _wait(80);
    if (!mounted) return;
    _setState(() => _cursor = 2);
    await _wait(50);
    if (!mounted) return;
    _setState(() {
      _phase = _Phase.bag;
      _cursor = 0;
      _text.value = '';
    });
    await _wait(80);
    if (!mounted) return;
    await _play(b.useOldManBall());
  }

  // Trata comandos do controle conforme o menu aberto.
  void _onBtn(Btn btn) {
    if (b.isOldManTutorial) return;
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
        _setState(() {
          final step = btn == Btn.up ? -1 : 1;
          _cursor = (_cursor + step + n) % n;
        });
      } else if (btn == Btn.a || btn == Btn.b) {
        if (btn == Btn.b) AudioService.instance.sfx('sfx_cancel');
        final choice = btn == Btn.b
            ? -1
            : (_cursor >= b.player.moves.length ? -1 : _cursor);
        _setState(() => _phase = _Phase.busy);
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
        _grid(btn, max(1, b.playerMoves.length));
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
        if (btn == Btn.b && _phase == _Phase.forced && _optionalSwitch) {
          _optionalSwitch = false;
          _toMain();
        }
        if (btn == Btn.b && _phase == _Phase.bagTarget) {
          _setState(() {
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
    _setState(() => _cursor = i);
    _onBtn(Btn.a);
  }

  // Move o cursor em grade de duas colunas.
  void _grid(Btn btn, int n) {
    _setState(() {
      var c = _cursor;
      if (btn == Btn.left && c % 2 == 1) c--;
      if (btn == Btn.right && c % 2 == 0 && c + 1 < n) c++;
      if (btn == Btn.up && c >= 2) c -= 2;
      if (btn == Btn.down && c + 2 < n) c += 2;
      _cursor = c;
    });
  }

  // Move o cursor em lista que dá a volta.
  void _list(Btn btn, int n) {
    if (n <= 0) return;
    _setState(() {
      if (btn == Btn.up) _cursor = (_cursor - 1 + n) % n;
      if (btn == Btn.down) _cursor = (_cursor + 1) % n;
    });
  }

  void _toMain() => _setState(() {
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

  // Abre golpes, time, mochila ou tenta fugir.
  void _selectMain() {
    if (b.isSafari) {
      switch (_cursor) {
        case 0:
          _play(b.useSafariBall());
        case 1:
          _play(b.throwSafariBait());
        case 2:
          _play(b.throwSafariRock());
        case 3:
          AudioService.instance.sfx('sfx_run');
          _play(b.run());
      }
      return;
    }
    switch (_cursor) {
      case 0:
        _setState(() {
          _phase = _Phase.moves;
          _cursor = 0;
        });
      case 1:
        _setState(() {
          _phase = _Phase.team;
          _cursor = b.playerIdx;
          _text.value = Data.string(
            'battle_choose_creature',
            'Escolha um POKéMON.',
          );
        });
      case 2:
        _setState(() {
          _phase = _Phase.bag;
          _cursor = 0;
          _text.value = '';
        });
      case 3:
        AudioService.instance.sfx('sfx_run');
        _play(b.run());
    }
  }

  // Valida PP e bloqueios antes de usar o golpe.
  void _selectMove() {
    final moves = b.playerMoves;
    if (moves.isEmpty || moves.every((m) => m.pp <= 0)) {
      _play(b.fight(-1));
      return;
    }
    if (_cursor >= moves.length) return;
    if (moves[_cursor].pp <= 0) {
      _setState(() => _text.value = Data.string(
            'battle_no_pp',
            'Sem PP para esse golpe!',
          ));
      return;
    }
    if (b.isMoveDisabled(_cursor)) {
      _setState(() => _text.value = Data.string(
            'battle_disabled',
            'Esse golpe está desabilitado!',
          ));
      return;
    }
    _play(b.fight(_cursor));
  }

  Widget _bottom() {
    return ValueListenableBuilder<String>(
      valueListenable: _text,
      builder: (context, text, _) => _bottomFor(text),
    );
  }

  // Monta o menu inferior conforme a fase atual.
  Widget _bottomFor(String text) {
    final move = (_phase == _Phase.moves && _cursor < b.playerMoves.length)
        ? b.playerMoves[_cursor]
        : null;
    return HudBox(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: switch (_phase) {
        _Phase.main => Column(
            key: const Key('battle-main-menu'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _dialogue(text, cols: 24),
              const SizedBox(height: 1),
              Row(
                  children: b.isSafari
                      ? [
                          Expanded(
                            child: _BattleMenuRow(
                              label: Data.format(
                                'battle_safari_ball',
                                {'count': '${b.state.safariBalls}'},
                                'BALL×{count}',
                              ),
                              selected: _cursor == 0,
                              height: 11,
                              onTap: () => _tap(0),
                            ),
                          ),
                          Expanded(
                            child: _BattleMenuRow(
                              label: Data.string('battle_safari_bait', 'ISCA'),
                              selected: _cursor == 1,
                              height: 11,
                              onTap: () => _tap(1),
                            ),
                          ),
                        ]
                      : [
                          Expanded(
                            child: _BattleMenuRow(
                              label: Data.string('battle_fight', 'LUTAR'),
                              selected: _cursor == 0,
                              height: 11,
                              onTap: () => _tap(0),
                            ),
                          ),
                          Expanded(
                            child: _BattleMenuRow(
                              label: Data.string('battle_creature', 'PKMN'),
                              selected: _cursor == 1,
                              height: 11,
                              onTap: () => _tap(1),
                            ),
                          ),
                        ]),
              Row(
                  children: b.isSafari
                      ? [
                          Expanded(
                            child: _BattleMenuRow(
                              label: Data.string('battle_safari_rock', 'PEDRA'),
                              selected: _cursor == 2,
                              height: 11,
                              onTap: () => _tap(2),
                            ),
                          ),
                          Expanded(
                            child: _BattleMenuRow(
                              label: Data.string('battle_run', 'FUGIR'),
                              selected: _cursor == 3,
                              height: 11,
                              onTap: () => _tap(3),
                            ),
                          ),
                        ]
                      : [
                          Expanded(
                            child: _BattleMenuRow(
                              label: Data.string('battle_bag', 'MOCHILA'),
                              selected: _cursor == 2,
                              height: 11,
                              onTap: () => _tap(2),
                            ),
                          ),
                          Expanded(
                            child: _BattleMenuRow(
                              label: Data.string('battle_run', 'FUGIR'),
                              selected: _cursor == 3,
                              height: 11,
                              onTap: () => _tap(3),
                            ),
                          ),
                        ]),
            ],
          ),
        _Phase.moves => Row(children: [
            SizedBox(
              width: 64,
              child: move == null
                  ? const SizedBox.shrink()
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RedText(
                            Data.format(
                              'battle_pp',
                              {'value': '${move.pp}/${move.maxPp}'},
                              'PP ${move.pp}/${move.maxPp}',
                            ),
                            maxWidth: 64,
                          ),
                          TypeBadge(move.move.type, fontSize: 5),
                          RedText(
                            Data.format(
                              'battle_pwr',
                              {'value': '${move.move.power}'},
                              'PWR ${move.move.power}',
                            ),
                            maxWidth: 64,
                          ),
                        ],
                      ),
                    ),
            ),
            Expanded(
              child: b.playerMoves.isEmpty
                  ? _BattleMenuRow(
                      label: Data.string('battle_effort', 'ESFORÇO'),
                      selected: true,
                      onTap: () => _tap(0))
                  : Column(children: [
                      for (var i = 0; i < b.playerMoves.length; i++)
                        _BattleMenuRow(
                          label: b.playerMoves[i].move.name,
                          selected: i == _cursor,
                          enabled:
                              b.playerMoves[i].pp > 0 && !b.isMoveDisabled(i),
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
              child: RedText(text.isNotEmpty ? text : _bagDesc,
                  style: Gb.text(size: 8)),
            ),
            SizedBox(
              width: 100,
              child: Column(children: [
                for (var k = 0; k < _bagView.length; k++)
                  _BattleMenuRow(
                    label: _bagView[k].label,
                    selected: _cursor == _bagStart + k,
                    height: 9,
                    onTap: () => _tap(_bagStart + k),
                  ),
              ]),
            ),
          ]),
        _Phase.forget => Row(children: [
            Expanded(
              child: _dialogue(
                Data.string('forget_move', 'Esquecer qual golpe?'),
                cols: 12,
                maxLines: 3,
              ),
            ),
            SizedBox(
              width: 80,
              child: Column(children: [
                for (var i = 0; i < b.player.moves.length; i++)
                  _BattleMenuRow(
                    label: b.player.moves[i].move.name,
                    selected: i == _cursor,
                    height: 7,
                    onTap: () => _tap(i),
                  ),
                _BattleMenuRow(
                  label: Data.string('battle_not_learn', 'NÃO APRENDER'),
                  selected: _cursor == b.player.moves.length,
                  height: 7,
                  onTap: () => _tap(b.player.moves.length),
                ),
              ]),
            ),
          ]),
        _ => _dialogue(text, cols: 24, arrow: _arrowOn),
      },
    );
  }
}
