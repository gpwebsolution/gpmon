/// Menu de pausa: criaturas, mochila, salvar, controles e sair.
library;

import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/input.dart';
import '../game/maps.dart';
import '../game/models.dart';
import '../game/tm_logic.dart';
import 'gb.dart';

enum _Ph { menu, team, bag, bagTarget, summary, confirm, tm, tmTarget, tmSlot }

class PauseOverlay extends StatefulWidget {
  final GameController ctrl;
  const PauseOverlay({super.key, required this.ctrl});

  @override
  State<PauseOverlay> createState() => _PauseOverlayState();
}

class _PauseOverlayState extends State<PauseOverlay> {
  _Ph _ph = _Ph.menu;
  int _cursor = 0;
  int _summaryIdx = 0;
  int _tmTarget = 0;
  String _tmId = '';
  String _msg = '';

  List<TmDef> get _ownedTms => [
        for (final tm in Data.tms.values)
          if (s.itemCount(tm.item) > 0) tm,
      ];

  GameController get c => widget.ctrl;
  GameState get s => c.state;

  @override
  void initState() {
    super.initState();
    c.input.push(_onBtn);
  }

  @override
  void dispose() {
    c.input.remove(_onBtn);
    super.dispose();
  }

  List<String> get _menu => [
        'CRIATURAS',
        'MOCHILA',
        'GPDEX',
        'SALVAR',
        'MÚSICA',
        'EFEITOS',
        'SOM: ${c.muted ? 'NÃO' : 'SIM'}',
        'TOQUE: ${c.touchControls ? 'SIM' : 'NÃO'}',
        'TÍTULO',
        'FECHAR',
      ];

  int get _count => switch (_ph) {
        _Ph.menu => _menu.length,
        _Ph.team || _Ph.bagTarget || _Ph.tmTarget => s.team.length,
        _Ph.bag => 4,
        _Ph.confirm => 2,
        _Ph.summary => 1,
        _Ph.tmSlot => s.team.isEmpty ? 0 : s.team[_tmTarget].moves.length,
        _Ph.tm => _ownedTms.length,
      };

  void _onBtn(Btn b) {
    if (_ph == _Ph.menu && (b == Btn.left || b == Btn.right)) {
      if (_cursor == 4 || _cursor == 5) {
        final delta = b == Btn.left ? -1 : 1;
        AudioService.instance.sfx('sfx_move');
        setState(() {
          if (_cursor == 4) {
            c.adjustBgm(delta);
          } else {
            c.adjustSfx(delta);
          }
        });
        return;
      }
    }
    if (b == Btn.up || b == Btn.down) {
      final n = _count;
      if (n > 0) {
        AudioService.instance.sfx('sfx_move');
        setState(() {
          _msg = '';
          _cursor = (_cursor + (b == Btn.up ? -1 : 1) + n) % n;
        });
      }
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_move');
      _back();
      return;
    }
    if (b == Btn.a) _select(_cursor);
  }

  void _back() {
    setState(() {
      _msg = '';
      switch (_ph) {
        case _Ph.menu:
          c.closePause();
        case _Ph.team:
        case _Ph.bag:
        case _Ph.confirm:
          _ph = _Ph.menu;
          _cursor = 0;
        case _Ph.bagTarget:
          _ph = _Ph.bag;
          _cursor = 0;
        case _Ph.summary:
          _ph = _Ph.team;
          _cursor = _summaryIdx;
        case _Ph.tm:
          _ph = _Ph.bag;
          _cursor = 2;
        case _Ph.tmTarget:
          _ph = _Ph.tm;
          _cursor = 0;
        case _Ph.tmSlot:
          _ph = _Ph.tmTarget;
          _cursor = _tmTarget;
      }
    });
  }

  Future<void> _select(int i) async {
    AudioService.instance.sfx('sfx_select');
    switch (_ph) {
      case _Ph.menu:
        switch (i) {
          case 0:
            setState(() {
              _ph = _Ph.team;
              _cursor = 0;
              _msg = s.team.isEmpty ? 'Você ainda não tem criaturas.' : '';
            });
          case 1:
            setState(() {
              _ph = _Ph.bag;
              _cursor = 0;
            });
          case 2:
            c.closePause();
            c.openDex();
          case 3:
            setState(() => _msg = 'Salvando...');
            final ok = await c.saveGame();
            if (mounted) {
              setState(() => _msg = ok ? 'Jogo salvo!' : 'Falha ao salvar.');
            }
          case 4:
            c.adjustBgm(1);
            setState(() {});
          case 5:
            c.adjustSfx(1);
            setState(() {});
          case 6:
            c.toggleMute();
            setState(() {});
          case 7:
            c.toggleTouch();
            setState(() {});
          case 8:
            setState(() {
              _ph = _Ph.confirm;
              _cursor = 1;
              _msg = 'Sair sem salvar?';
            });
          case 9:
            c.closePause();
        }
      case _Ph.team:
        if (i < s.team.length) {
          setState(() {
            _summaryIdx = i;
            _ph = _Ph.summary;
          });
        }
      case _Ph.bag:
        if (i == 0) {
          if (s.itemCount('potion') <= 0) {
            setState(() => _msg = 'Você não tem Poções!');
          } else if (s.team.isEmpty) {
            setState(() => _msg = 'Sem criaturas.');
          } else {
            setState(() {
              _ph = _Ph.bagTarget;
              _cursor = 0;
              _msg = 'Usar Poção em quem?';
            });
          }
        } else if (i == 1) {
          setState(() => _msg = 'Use Esferas durante uma batalha selvagem.');
        } else if (i == 2) {
          if (_ownedTms.isEmpty) {
            setState(() => _msg = 'Você ainda não tem TMs.');
          } else {
            setState(() {
              _ph = _Ph.tm;
              _cursor = 0;
              _msg = 'Usar qual TM?';
            });
          }
        } else {
          _back();
        }
      case _Ph.bagTarget:
        if (i < s.team.length) {
          final m = c.usePotionOutside(s.team[i]);
          setState(() => _msg = m);
        }
      case _Ph.tm:
        if (i < _ownedTms.length) {
          setState(() {
            _tmId = _ownedTms[i].id;
            _ph = _Ph.tmTarget;
            _cursor = 0;
            _msg = 'Ensinar a quem?';
          });
        }
      case _Ph.tmTarget:
        if (i < s.team.length) {
          final result = c.teachTm(_tmId, s.team[i]);
          setState(() {
            _msg = result.message;
            if (result.status == TmTeachStatus.needsSlot) {
              _tmTarget = i;
              _ph = _Ph.tmSlot;
              _cursor = 0;
            } else if (result.learned) {
              _ph = _Ph.tm;
              _cursor = 0;
            }
          });
        }
      case _Ph.tmSlot:
        if (i < s.team[_tmTarget].moves.length) {
          final result = c.teachTm(_tmId, s.team[_tmTarget], replaceSlot: i);
          setState(() {
            _msg = result.message;
            if (result.learned) {
              _ph = _Ph.tm;
              _cursor = 0;
            }
          });
        }
      case _Ph.confirm:
        if (i == 0) {
          c.closePause();
          c.exitToTitle();
        } else {
          _back();
        }
      case _Ph.summary:
        _back();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GbScaled(
      child: Stack(children: [
        if (_ph == _Ph.menu || _ph == _Ph.confirm) _menuBox(),
        if (_ph == _Ph.team || _ph == _Ph.bagTarget || _ph == _Ph.tmTarget)
          _teamScreen(),
        if (_ph == _Ph.bag) _bagScreen(),
        if (_ph == _Ph.tm) _tmScreen(),
        if (_ph == _Ph.tmSlot) _tmSlotScreen(),
        if (_ph == _Ph.summary) _summaryScreen(),
        if (_msg.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 24,
            child: GbBox(
              padding: const EdgeInsets.fromLTRB(6, 4, 6, 2),
              child: Text(_msg, style: Gb.text(size: 8)),
            ),
          ),
      ]),
    );
  }

  Widget _menuBox() {
    final confirm = _ph == _Ph.confirm;
    final items = confirm ? const ['SIM', 'NÃO'] : _menu;
    return Positioned(
      right: 0,
      top: 0,
      child: GbBox(
        padding: const EdgeInsets.fromLTRB(2, 4, 6, 4),
        child: IntrinsicWidth(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(Maps.get(s.mapId).name.toUpperCase(),
                style: Gb.text(size: 7, color: Gb.mid)),
            for (var i = 0; i < items.length; i++)
              if (!confirm && (i == 4 || i == 5))
                VolumeRow(
                  label: items[i],
                  selected: i == _cursor,
                  value: i == 4 ? c.bgmStep / 8 : c.sfxStep / 8,
                  height: 13,
                  onTap: () {
                    setState(() => _cursor = i);
                    _select(i);
                  },
                )
              else
                MenuRow(
                  label: items[i],
                  selected: i == _cursor,
                  height: 13,
                  onTap: () {
                    setState(() => _cursor = i);
                    _select(i);
                  },
                ),
          ]),
        ),
      ),
    );
  }

  Widget _teamScreen() {
    return Positioned.fill(
      bottom: _msg.isNotEmpty ? 24 : 0,
      child: GbBox(
        padding: const EdgeInsets.all(3),
        child: Column(children: [
          for (var i = 0; i < s.team.length; i++) _teamRow(i),
        ]),
      ),
    );
  }

  Widget _teamRow(int i) {
    final cr = s.team[i];
    final sel = i == _cursor;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() => _cursor = i);
        _select(i);
      },
      child: Container(
        height: 21,
        color: sel ? Gb.shade : null,
        child: Row(children: [
          SizedBox(
              width: 8, child: Text(sel ? '»' : '', style: Gb.text(size: 7))),
          PixelImage(cr.species.frontAsset, size: 19, shiny: cr.shiny),
          const SizedBox(width: 3),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(creatureLine(cr),
                      maxLines: 1,
                      style: Gb.text(
                          size: 7.5, color: cr.fainted ? Gb.mid : Gb.ink)),
                  HpBar(fraction: cr.hp / cr.maxHp, width: 50),
                ]),
          ),
          Text('${cr.hp}/${cr.maxHp}', style: Gb.text(size: 7)),
        ]),
      ),
    );
  }

  Widget _bagScreen() {
    return Positioned.fill(
      bottom: _msg.isNotEmpty ? 24 : 0,
      child: GbBox(
        padding: const EdgeInsets.all(4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('MOCHILA', style: Gb.text(size: 9)),
          const SizedBox(height: 4),
          for (var i = 0; i < 3; i++)
            GestureDetector(
              onTap: () {
                setState(() => _cursor = i);
                _select(i);
              },
              child: Row(children: [
                SizedBox(
                    width: 8,
                    child:
                        Text(i == _cursor ? '»' : '', style: Gb.text(size: 7))),
                PixelImage(
                    i == 0
                        ? 'assets/images/potion.png'
                        : 'assets/images/ball.png',
                    size: 14),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    i == 2
                        ? 'TMs  x${_ownedTms.length}'
                        : '${Data.items[i == 0 ? 'potion' : 'ball']!.name.toUpperCase()}  x${s.itemCount(i == 0 ? 'potion' : 'ball')}',
                    style: Gb.text(),
                  ),
                ),
              ]),
            ),
          MenuRow(
              label: 'VOLTAR',
              selected: _cursor == 3,
              height: 16,
              onTap: () => _select(3)),
          const Spacer(),
          Text(
            switch (_cursor) {
              0 => Data.items['potion']!.desc,
              1 => Data.items['ball']!.desc,
              2 => 'Máquinas Técnicas ensinam golpes.',
              _ => '',
            },
            style: Gb.text(size: 7.5),
          ),
        ]),
      ),
    );
  }

  Widget _tmScreen() {
    final tms = _ownedTms;
    return Positioned.fill(
      bottom: _msg.isNotEmpty ? 24 : 0,
      child: GbBox(
        padding: const EdgeInsets.all(3),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('MÁQUINAS TÉCNICAS', style: Gb.text(size: 8)),
          const SizedBox(height: 2),
          for (var i = 0; i < tms.length; i++)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                setState(() => _cursor = i);
                _select(i);
              },
              child: Container(
                height: 15,
                color: i == _cursor ? Gb.shade : null,
                child: Row(children: [
                  SizedBox(
                      width: 7,
                      child: Text(i == _cursor ? '»' : '',
                          style: Gb.text(size: 7))),
                  Expanded(
                    child: Text(
                      Data.moves[tms[i].move]!.name.toUpperCase(),
                      maxLines: 1,
                      style: Gb.text(size: 7.5),
                    ),
                  ),
                  Text('x${s.itemCount(tms[i].item)}', style: Gb.text(size: 7)),
                ]),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _tmSlotScreen() {
    final cr = s.team[_tmTarget];
    final move = Data.moves[Data.tms[_tmId]!.move]!;
    return Positioned.fill(
      bottom: _msg.isNotEmpty ? 24 : 0,
      child: GbBox(
        padding: const EdgeInsets.all(4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${cr.name} quer aprender ${move.name}.',
              style: Gb.text(size: 7.5)),
          Text('Esquecer qual golpe?', style: Gb.text(size: 7)),
          const SizedBox(height: 3),
          for (var i = 0; i < cr.moves.length; i++)
            MenuRow(
              label:
                  '${cr.moves[i].move.name}  ${cr.moves[i].pp}/${cr.moves[i].move.pp}',
              selected: i == _cursor,
              height: 17,
              onTap: () {
                setState(() => _cursor = i);
                _select(i);
              },
            ),
        ]),
      ),
    );
  }

  Widget _summaryScreen() {
    if (_summaryIdx >= s.team.length) return const SizedBox.shrink();
    final cr = s.team[_summaryIdx];
    return Positioned.fill(
      child: GbBox(
        padding: const EdgeInsets.all(4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 62,
            child: Column(children: [
              PixelImage(cr.species.frontAsset, size: 60, shiny: cr.shiny),
              Text(cr.type.label,
                  style: Gb.text(size: 7.5, color: cr.type.color)),
              const SizedBox(height: 3),
              XpBar(percent: cr.xpPercent, width: 36),
              Text(
                cr.level >= 100
                    ? 'XP MAX'
                    : 'XP ${cr.xp}/${Data.xpForLevel(cr.level + 1, cr.growth)}',
                style: Gb.text(size: 6.5),
              ),
            ]),
          ),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(creatureLine(cr), style: Gb.text(size: 9)),
              HpBar(fraction: cr.hp / cr.maxHp, width: 50),
              Text('${cr.hp}/${cr.maxHp}', style: Gb.text(size: 7)),
              const SizedBox(height: 2),
              Text('ATQ ${cr.attack}  DEF ${cr.defense}',
                  style: Gb.text(size: 7.5)),
              Text('VEL ${cr.speed}', style: Gb.text(size: 7.5)),
              const SizedBox(height: 3),
              for (final m in cr.moves)
                Text('${m.move.name} ${m.pp}/${m.move.pp}',
                    maxLines: 1,
                    style: Gb.text(size: 7, color: m.move.type.color)),
            ]),
          ),
        ]),
      ),
    );
  }
}
