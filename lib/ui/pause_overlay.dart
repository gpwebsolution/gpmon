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
import 'fx/creature_sprite.dart';
import 'gb.dart';
import 'options_panel.dart';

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
  bool _optionsOpen = false;

  List<TmDef> get _ownedTms => [
        for (final tm in Data.tms.values)
          if (s.itemCount(tm.item) > 0) tm,
      ];

  static const Map<String, int> _pocketOrder = {
    'items': 0,
    'balls': 1,
    'tms': 2,
    'key': 3,
  };

  List<String> get _bagIds {
    final ids = [
      for (final e in s.items.entries)
        if (e.value > 0 && Data.items.containsKey(e.key)) e.key,
    ];
    ids.sort((a, b) {
      final ia = Data.items[a]!;
      final ib = Data.items[b]!;
      final pa = _pocketOrder[ia.pocket] ?? 9;
      final pb = _pocketOrder[ib.pocket] ?? 9;
      if (pa != pb) return pa.compareTo(pb);
      return ia.name.compareTo(ib.name);
    });
    return ids;
  }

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
        Data.string('team', 'CRIATURAS'),
        Data.string('bag', 'MOCHILA'),
        Data.string('dex', 'GPDEX'),
        Data.string('save', 'SALVAR'),
        Data.string('options', 'OPÇÕES'),
        Data.string('title', 'TÍTULO'),
        Data.string('close', 'FECHAR'),
      ];

  int get _count => switch (_ph) {
        _Ph.menu => _menu.length,
        _Ph.team || _Ph.bagTarget || _Ph.tmTarget => s.team.length,
        _Ph.bag => _bagIds.length + 1,
        _Ph.confirm => 2,
        _Ph.summary => 1,
        _Ph.tmSlot => s.team.isEmpty ? 0 : s.team[_tmTarget].moves.length,
        _Ph.tm => _ownedTms.length,
      };

  void _onBtn(Btn b) {
    if (b == Btn.up || b == Btn.down) {
      final n = _count;
      if (n > 0) {
        AudioService.instance.sfx('sfx_cursor');
        setState(() {
          _msg = '';
          _cursor = (_cursor + (b == Btn.up ? -1 : 1) + n) % n;
        });
      }
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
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
          _cursor = 0;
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
              _msg = s.team.isEmpty
                  ? Data.string('team_empty', 'Você ainda não tem criaturas.')
                  : '';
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
            setState(() => _msg = Data.string('saving', 'Salvando...'));
            final ok = await c.saveGame();
            if (mounted) {
              AudioService.instance.sfx(ok ? 'sfx_save' : 'sfx_menu_error');
              setState(() => _msg = ok
                  ? Data.string('saved', 'Jogo salvo!')
                  : Data.string('save_failed', 'Falha ao salvar.'));
            }
          case 4:
            setState(() {
              _optionsOpen = true;
              _msg = '';
            });
          case 5:
            setState(() {
              _ph = _Ph.confirm;
              _cursor = 1;
              _msg = Data.string('exit_without_save', 'Sair sem salvar?');
            });
          case 6:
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
        final ids = _bagIds;
        if (i >= ids.length) {
          _back();
          return;
        }
        final id = ids[i];
        final item = Data.items[id];
        if (item == null) return;
        if (item.isTm) {
          if (_ownedTms.isEmpty) {
            setState(() =>
                _msg = Data.string('pause_no_tms', 'Você ainda não tem TMs.'));
          } else {
            setState(() {
              _ph = _Ph.tm;
              _cursor = 0;
              _msg = Data.string('pause_which_tm', 'Usar qual TM?');
            });
          }
        } else if (id == 'potion') {
          if (s.itemCount('potion') <= 0) {
            setState(() =>
                _msg = Data.string('pause_no_potions', 'Você não tem Poções!'));
          } else if (s.team.isEmpty) {
            setState(() =>
                _msg = Data.string('pause_no_creatures', 'Sem criaturas.'));
          } else {
            setState(() {
              _ph = _Ph.bagTarget;
              _cursor = 0;
              _msg = Data.string('pause_potion_who', 'Usar Poção em quem?');
            });
          }
        } else if (item.isBall) {
          setState(() => _msg = Data.string(
              'pause_use_ball', 'Use Esferas durante uma batalha selvagem.'));
        } else if (item.isMedicine) {
          setState(() => _msg = Data.string(
              'pause_use_medicine', 'Use este item durante a batalha.'));
        } else if (item.isStone) {
          setState(() => _msg = Data.string(
              'pause_use_stone', 'Pedras evoluem criaturas na GPDEX.'));
        } else {
          setState(() => _msg = item.desc);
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
            _msg = Data.string('pause_teach_who', 'Ensinar a quem?');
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
        if (_optionsOpen)
          Positioned.fill(
            child: OptionsPanel(
              ctrl: c,
              onClose: () => setState(() => _optionsOpen = false),
            ),
          ),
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
    final items =
        confirm ? [Data.string('yes', 'SIM'), Data.string('no', 'NÃO')] : _menu;
    return Positioned(
      right: 0,
      top: 0,
      child: GbBox(
        padding: const EdgeInsets.fromLTRB(2, 4, 6, 4),
        child: IntrinsicWidth(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(Maps.get(s.mapId).name.toUpperCase(),
                style: Gb.text(size: 7, color: Gb.mid)),
            Text('¥${s.money}', style: Gb.text(size: 7)),
            if (s.badgeCount > 0)
              Row(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < badgeNames.length; i++)
                  if (s.hasBadge(i)) PixelImage(badgeIconAsset(i), size: 8),
              ]),
            for (var i = 0; i < items.length; i++)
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
    final ids = _bagIds;
    final total = ids.length + 1;
    final start = (_cursor - 2).clamp(0, (total - 5).clamp(0, total));
    final end = (start + 5).clamp(0, total);
    final selected = _cursor < ids.length ? Data.items[ids[_cursor]] : null;
    return Positioned.fill(
      bottom: _msg.isNotEmpty ? 24 : 0,
      child: GbBox(
        padding: const EdgeInsets.all(4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(Data.string('bag', 'MOCHILA'), style: Gb.text(size: 9)),
            const Spacer(),
            Text('¥${s.money}', style: Gb.text(size: 8)),
          ]),
          const SizedBox(height: 3),
          for (var i = start; i < end; i++)
            if (i == ids.length)
              MenuRow(
                  label: Data.string('opt_back', 'VOLTAR'),
                  selected: i == _cursor,
                  height: 14,
                  onTap: () {
                    setState(() => _cursor = i);
                    _select(i);
                  })
            else
              _bagItemRow(ids[i], i),
          const Spacer(),
          Text(
            selected?.desc ??
                (ids.isEmpty
                    ? Data.string('pause_bag_empty', 'A mochila está vazia.')
                    : Data.string('pause_bag_close', 'Fechar a mochila.')),
            style: Gb.text(size: 7.5),
          ),
        ]),
      ),
    );
  }

  Widget _bagItemRow(String id, int index) {
    final item = Data.items[id];
    if (item == null) return const SizedBox.shrink();
    final sel = index == _cursor;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() => _cursor = index);
        _select(index);
      },
      child: Container(
        height: 14,
        color: sel ? Gb.shade : null,
        child: Row(children: [
          SizedBox(
              width: 8, child: Text(sel ? '»' : '', style: Gb.text(size: 7))),
          PixelImage(item.iconAsset, size: 12),
          const SizedBox(width: 3),
          Expanded(
            child: Text(
              '${item.name.toUpperCase()}  x${s.itemCount(id)}',
              maxLines: 1,
              style: Gb.text(size: 7.5),
            ),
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
          Text(Data.string('tm_title', 'MÁQUINAS TÉCNICAS'),
              style: Gb.text(size: 8)),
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
          Text(
              Data.format(
                'learn_move',
                {'name': cr.name, 'move': move.name},
                '${cr.name} quer aprender ${move.name}.',
              ),
              style: Gb.text(size: 7.5)),
          Text(Data.string('forget_move', 'Esquecer qual golpe?'),
              style: Gb.text(size: 7)),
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
              CreatureSprite(
                asset: cr.species.frontAsset,
                size: 60,
                shiny: cr.shiny,
              ),
              Text(cr.type.label,
                  style: Gb.text(size: 7.5, color: cr.type.color)),
              const SizedBox(height: 3),
              XpBar(percent: cr.xpPercent, width: 36),
              Text(
                cr.level >= 100
                    ? Data.string('xp_max', 'XP MAX')
                    : Data.format(
                        'stat_xp',
                        {
                          'value':
                              '${cr.xp}/${Data.xpForLevel(cr.level + 1, cr.growth)}',
                        },
                        'XP ${cr.xp}/${Data.xpForLevel(cr.level + 1, cr.growth)}',
                      ),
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
              Text(
                  '${Data.string('stat_attack', 'ATQ')} ${cr.attack}  '
                  '${Data.string('stat_defense', 'DEF')} ${cr.defense}',
                  style: Gb.text(size: 7.5)),
              Text('${Data.string('stat_speed', 'VEL')} ${cr.speed}',
                  style: Gb.text(size: 7.5)),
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
