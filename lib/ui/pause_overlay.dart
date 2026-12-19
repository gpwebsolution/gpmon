/// Menu de pausa: criaturas, mochila, salvar, controles e sair.
library;

import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/evolution_logic.dart';
import '../game/field_moves.dart';
import '../game/input.dart';
import '../game/maps.dart';
import '../game/models.dart';
import '../game/pp_up_logic.dart';
import '../game/tm_logic.dart';
import '../game/town_map.dart';
import 'fx/creature_sprite.dart';
import 'fx/palette_image.dart';
import 'fx/phase5_palettes.dart';
import 'gb.dart';
import 'options_panel.dart';
import 'town_map_view.dart';
import 'trainer_card_view.dart';
import 'trade_animation.dart';

enum _Ph {
  menu,
  team,
  bag,
  bagTarget,
  summary,
  confirm,
  tm,
  tmTarget,
  tmSlot,
  ppTarget,
  ppSlot,
  stoneTarget,
  rareTarget,
  fly,
  card,
}

enum _MenuItem { team, bag, dex, fly, save, options, test, title, card, close }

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
  int _ppTarget = 0;
  String _tmId = '';
  String _ppItem = '';
  String _medicineItem = '';
  String _stoneItem = '';
  bool _tradeAnim = false;
  String? _tradeGive;
  String? _tradeReceive;
  String _msg = '';
  int _pocket = 0;
  bool _optionsOpen = false;

  List<TmDef> get _ownedTms => [
        for (final tm in Data.tms.values)
          if (s.itemCount(tm.item) > 0) tm,
      ];

  static const List<String> _pocketIds = ['items', 'balls', 'tms', 'key'];

  static const Map<String, String> _pocketFallback = {
    'items': 'ITENS',
    'balls': 'ESFERAS',
    'tms': 'MÁQUINAS',
    'key': 'CHAVE',
  };

  String get _pocketId => _pocketIds[_pocket];

  String get _pocketLabel =>
      Data.string('bag_pocket_$_pocketId', _pocketFallback[_pocketId] ?? '');

  List<String> get _bagIds {
    final ids = [
      for (final e in s.pocket(_pocketId).entries)
        if (e.value > 0 && Data.items.containsKey(e.key)) e.key,
    ];
    ids.sort((a, b) => Data.items[a]!.name.compareTo(Data.items[b]!.name));
    return ids;
  }

  int get _firstPocketWithItems {
    for (var i = 0; i < _pocketIds.length; i++) {
      if (s.pocket(_pocketIds[i]).isNotEmpty) return i;
    }
    return 0;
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

  List<_MenuItem> get _menuItems => [
        _MenuItem.team,
        _MenuItem.bag,
        _MenuItem.dex,
        if (FieldMoves.canFly(s)) _MenuItem.fly,
        _MenuItem.save,
        _MenuItem.options,
        if (c.testModeEnabled) _MenuItem.test,
        _MenuItem.title,
        _MenuItem.card,
        _MenuItem.close,
      ];

  List<String> get _menu => [
        for (final item in _menuItems)
          switch (item) {
            _MenuItem.team => Data.string('team', 'CRIATURAS'),
            _MenuItem.bag => Data.string('bag', 'MOCHILA'),
            _MenuItem.dex => Data.string('dex', 'GPDEX'),
            _MenuItem.fly => Data.string('pause_fly', 'VOAR'),
            _MenuItem.save => Data.string('save', 'SALVAR'),
            _MenuItem.options => Data.string('options', 'OPÇÕES'),
            _MenuItem.test => Data.string('pause_test', 'MODO TESTE'),
            _MenuItem.title => Data.string('title', 'TÍTULO'),
            _MenuItem.card => Data.string('card', 'FICHA'),
            _MenuItem.close => Data.string('close', 'FECHAR'),
          },
      ];

  List<FlyWarp> get _flyTargets => FieldMoves.visitedTowns(s);

  int get _count => switch (_ph) {
        _Ph.menu => _menu.length,
        _Ph.team ||
        _Ph.bagTarget ||
        _Ph.tmTarget ||
        _Ph.ppTarget ||
        _Ph.stoneTarget ||
        _Ph.rareTarget =>
          s.team.length,
        _Ph.bag => _bagIds.length + 1,
        _Ph.confirm => 2,
        _Ph.summary => 1,
        _Ph.card => 1,
        _Ph.tmSlot => s.team.isEmpty ? 0 : s.team[_tmTarget].moves.length,
        _Ph.ppSlot => s.team.isEmpty ? 0 : s.team[_ppTarget].moves.length,
        _Ph.tm => _ownedTms.length,
        _Ph.fly => _flyTargets.length,
      };

  void _onBtn(Btn b) {
    if (_ph == _Ph.bag && (b == Btn.left || b == Btn.right)) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() {
        _msg = '';
        _cursor = 0;
        _pocket = (_pocket + (b == Btn.right ? 1 : -1) + _pocketIds.length) %
            _pocketIds.length;
      });
      return;
    }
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
        case _Ph.card:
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
        case _Ph.ppTarget:
          _ph = _Ph.bag;
          _cursor = 0;
        case _Ph.ppSlot:
          _ph = _Ph.ppTarget;
          _cursor = _ppTarget;
        case _Ph.stoneTarget:
        case _Ph.rareTarget:
          _ph = _Ph.bag;
          _cursor = 0;
        case _Ph.fly:
          _ph = _Ph.menu;
          _cursor = 0;
      }
    });
  }

  Future<void> _select(int i) async {
    AudioService.instance.sfx('sfx_select');
    switch (_ph) {
      case _Ph.menu:
        final items = _menuItems;
        if (i >= items.length) return;
        switch (items[i]) {
          case _MenuItem.team:
            setState(() {
              _ph = _Ph.team;
              _cursor = 0;
              _msg = s.team.isEmpty
                  ? Data.string('team_empty', 'Você ainda não tem criaturas.')
                  : '';
            });
          case _MenuItem.bag:
            setState(() {
              _ph = _Ph.bag;
              _cursor = 0;
              _pocket = _firstPocketWithItems;
            });
          case _MenuItem.dex:
            c.closePause();
            c.openDex();
          case _MenuItem.fly:
            setState(() {
              _ph = _Ph.fly;
              _cursor = 0;
              _msg = Data.string('pause_fly_where', 'Voar para onde?');
            });
          case _MenuItem.save:
            setState(() => _msg = Data.string('saving', 'Salvando...'));
            final ok = await c.saveGame();
            if (mounted) {
              AudioService.instance.sfx(ok ? 'sfx_save' : 'sfx_menu_error');
              setState(() => _msg = ok
                  ? Data.string('saved', 'Jogo salvo!')
                  : Data.string('save_failed', 'Falha ao salvar.'));
            }
          case _MenuItem.options:
            setState(() {
              _optionsOpen = true;
              _msg = '';
            });
          case _MenuItem.test:
            c.closePause();
            c.openTestPanel();
          case _MenuItem.title:
            setState(() {
              _ph = _Ph.confirm;
              _cursor = 1;
              _msg = Data.string('exit_without_save', 'Sair sem salvar?');
            });
          case _MenuItem.card:
            setState(() {
              _ph = _Ph.card;
              _cursor = 0;
              _msg = '';
            });
          case _MenuItem.close:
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
        final kind = item.effect['kind'] as String? ?? '';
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
        } else if (item.isPpUp) {
          if (s.team.isEmpty) {
            setState(() =>
                _msg = Data.string('pause_no_creatures', 'Sem criaturas.'));
          } else {
            setState(() {
              _ppItem = id;
              _ph = _Ph.ppTarget;
              _cursor = 0;
              _msg = Data.string('pause_ppup_who', 'Usar PP Up em quem?');
            });
          }
        } else if (kind == 'heal' || kind == 'status' || kind == 'revive') {
          if (s.itemCount(id) <= 0) {
            setState(() => _msg = Data.format(
                  'pause_no_item',
                  {'name': item.name},
                  'Você não tem ${item.name}!',
                ));
          } else if (s.team.isEmpty) {
            setState(() =>
                _msg = Data.string('pause_no_creatures', 'Sem criaturas.'));
          } else {
            setState(() {
              _medicineItem = id;
              _ph = _Ph.bagTarget;
              _cursor = 0;
              _msg = Data.format(
                'pause_item_who',
                {'name': item.name},
                'Usar ${item.name} em quem?',
              );
            });
          }
        } else if (item.isRepel) {
          final steps = s.applyRepel(id);
          setState(() => _msg = steps <= 0
              ? Data.string('pause_repel_none', 'Você não tem Repelente!')
              : Data.format(
                  'pause_repel_used',
                  {'name': item.name, 'steps': '$steps'},
                  '${item.name} ativo por $steps passos.',
                ));
        } else if (item.isBall) {
          setState(() => _msg = Data.string(
              'pause_use_ball', 'Use Esferas durante uma batalha selvagem.'));
        } else if (item.isRareCandy) {
          if (s.itemCount('rare_candy') <= 0) {
            setState(() => _msg =
                Data.string('pause_no_rare_candy', 'Você não tem Doce Raro!'));
          } else if (s.team.isEmpty) {
            setState(() =>
                _msg = Data.string('pause_no_creatures', 'Sem criaturas.'));
          } else {
            setState(() {
              _ph = _Ph.rareTarget;
              _cursor = 0;
              _msg = Data.string('pause_rare_who', 'Usar Doce Raro em quem?');
            });
          }
        } else if (item.isMedicine) {
          setState(() => _msg = Data.string(
              'pause_use_medicine', 'Use este item durante a batalha.'));
        } else if (item.isBicycle) {
          final changed = FieldMoves.toggleBike(s);
          if (changed) {
            if (FieldMoves.canRideBike(s)) {
              AudioService.instance.playBgm('bgm_bikeriding', force: true);
            } else {
              AudioService.instance.playMap(s.mapId);
            }
          }
          setState(() => _msg = !changed
              ? Data.string('pause_no_bike', 'Você não tem Bicicleta!')
              : FieldMoves.canRideBike(s)
                  ? Data.string('pause_bike_on', 'Você montou na Bicicleta!')
                  : Data.string(
                      'pause_bike_off', 'Você desmontou da Bicicleta.'));
        } else if (item.isRod) {
          setState(() => _msg = Data.string('pause_rod_use',
              'Fique de frente para a água e aperte A para pescar.'));
        } else if (item.isEscapeRope) {
          if (c.useEscapeRope()) {
            c.closePause();
          } else {
            setState(() => _msg =
                Data.string('pause_no_rope', 'Você não tem Corda de Fuga!'));
          }
        } else if (item.isStone || item.isLinkCable) {
          if (s.team.isEmpty) {
            setState(() =>
                _msg = Data.string('pause_no_creatures', 'Sem criaturas.'));
          } else {
            setState(() {
              _stoneItem = id;
              _ph = _Ph.stoneTarget;
              _cursor = 0;
              _msg = item.isLinkCable
                  ? Data.string('pause_cable_who', 'Usar o Cabo Link em quem?')
                  : Data.string('pause_stone_who', 'Usar a pedra em quem?');
            });
          }
        } else {
          setState(() => _msg = item.desc);
        }
      case _Ph.bagTarget:
        if (i < s.team.length) {
          final m = c.useMedicineOutside(s.team[i], _medicineItem);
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
      case _Ph.ppTarget:
        if (i < s.team.length) {
          final cr = s.team[i];
          if (!PpUpLogic.anyAvailable(cr)) {
            setState(() => _msg = Data.format(
                  'pause_ppup_maxed',
                  {'name': cr.name},
                  '${cr.name} já está com todos os PPs no máximo.',
                ));
          } else {
            setState(() {
              _ppTarget = i;
              _ph = _Ph.ppSlot;
              _cursor = 0;
              _msg = Data.string(
                  'pause_ppup_move', 'Aumentar o PP de qual golpe?');
            });
          }
        }
      case _Ph.ppSlot:
        if (i < s.team[_ppTarget].moves.length) {
          final result = PpUpLogic.apply(s.team[_ppTarget], i);
          setState(() {
            _msg = result.message;
            if (result.raised) {
              s.useItem(_ppItem);
              _ph = _Ph.bag;
              _cursor = 0;
            }
          });
        }
      case _Ph.stoneTarget:
        if (i < s.team.length) {
          final cr = s.team[i];
          final cable = Data.items[_stoneItem]?.isLinkCable ?? false;
          final oldSpecies = cr.speciesId;
          final result = EvolutionLogic.useStone(cr, _stoneItem);
          setState(() {
            _msg = result.message;
            if (result.evolved) {
              // O Cabo Link é reutilizável; a pedra é consumida.
              if (!cable) {
                s.useItem(_stoneItem);
              }
              s.registerCaught(cr.speciesId);
              if (cable) {
                _tradeGive = oldSpecies;
                _tradeReceive = cr.speciesId;
                _tradeAnim = true;
              }
              _ph = _Ph.bag;
              _cursor = 0;
            }
          });
        }
      case _Ph.rareTarget:
        if (i < s.team.length) {
          final msg = c.useRareCandyOutside(s.team[i]);
          setState(() {
            _msg = msg;
            _ph = _Ph.bag;
            _cursor = 0;
          });
        }
      case _Ph.confirm:
        if (i == 0) {
          c.closePause();
          c.exitToTitle();
        } else {
          _back();
        }
      case _Ph.fly:
        final targets = _flyTargets;
        if (i < targets.length) {
          if (c.flyTo(targets[i].mapId)) {
            c.closePause();
            return;
          }
          setState(() =>
              _msg = Data.string('pause_fly_here', 'Não dá para voar daqui.'));
        }
      case _Ph.summary:
        _back();
      case _Ph.card:
        _back();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GbScaled(
      child: Stack(children: [
        if (_ph == _Ph.menu || _ph == _Ph.confirm) _menuBox(),
        if (_ph == _Ph.team ||
            _ph == _Ph.bagTarget ||
            _ph == _Ph.tmTarget ||
            _ph == _Ph.ppTarget ||
            _ph == _Ph.stoneTarget ||
            _ph == _Ph.rareTarget)
          _teamScreen(),
        if (_ph == _Ph.bag) _bagScreen(),
        if (_ph == _Ph.tm) _tmScreen(),
        if (_ph == _Ph.tmSlot) _tmSlotScreen(),
        if (_ph == _Ph.ppSlot) _ppSlotScreen(),
        if (_ph == _Ph.fly) _flyScreen(),
        if (_ph == _Ph.summary) _summaryScreen(),
        if (_ph == _Ph.card) _cardScreen(),
        if (_optionsOpen)
          Positioned.fill(
            child: OptionsPanel(
              ctrl: c,
              onClose: () => setState(() => _optionsOpen = false),
            ),
          ),
        if (_tradeAnim && _tradeGive != null && _tradeReceive != null)
          Positioned.fill(
            child: IgnorePointer(
              child: TradeAnimation(
                giveSpecies: _tradeGive!,
                receiveSpecies: _tradeReceive!,
                onCompleted: () {
                  if (mounted) setState(() => _tradeAnim = false);
                },
              ),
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
    final compact = items.length > 9 || s.testMode;
    final rowHeight = compact ? (items.length > 9 ? 10.0 : 11.0) : 13.0;
    return Positioned(
      right: 0,
      top: 0,
      child: GbBox(
        padding: const EdgeInsets.fromLTRB(2, 4, 6, 4),
        child: IntrinsicWidth(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              const PaletteImage(
                asset: 'assets/images/overworld/pokedex.png',
                width: 10,
                height: 20,
                palette: Phase5Palettes.townMap,
              ),
              const SizedBox(width: 2),
              Column(mainAxisSize: MainAxisSize.min, children: [
                Text(Maps.get(s.mapId).name.toUpperCase(),
                    style: Gb.text(size: 7, color: Gb.mid)),
                Text('¥${s.money}', style: Gb.text(size: 7)),
                if (s.badgeCount > 0)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    for (var i = 0; i < badgeNames.length; i++)
                      if (s.hasBadge(i)) PixelImage(badgeIconAsset(i), size: 8),
                  ]),
                if (s.testMode)
                  Text(
                    Data.string('test_mode_banner', 'MODO TESTE ATIVO'),
                    style: Gb.text(size: 5.5, color: const Color(0xFFD03030)),
                  ),
              ]),
            ]),
            for (var i = 0; i < items.length; i++)
              MenuRow(
                label: items[i],
                selected: i == _cursor,
                height: rowHeight,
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
          SizedBox(width: 8, child: sel ? const PixelCursor(size: 7) : null),
          PixelImage(cr.species.iconAsset, size: 16, palette: cr.spritePalette),
          const SizedBox(width: 3),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(children: [
                    Expanded(
                      child: AutoFitText(
                        creatureLine(cr),
                        style: Gb.text(size: 7.5),
                        color: cr.fainted ? Gb.mid : Gb.ink,
                      ),
                    ),
                    const SizedBox(width: 2),
                    TypeBadge(cr.type, fontSize: 5),
                  ]),
                  HpBar(fraction: cr.hp / cr.maxHp, width: 50),
                ]),
          ),
          SizedBox(
            width: 34,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${cr.hp}/${cr.maxHp}', style: Gb.text(size: 7)),
                  Text(
                    statusLabel(cr.status),
                    style: Gb.text(
                      size: 6,
                      color: cr.status == Status.none ? Gb.mid : Gb.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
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
            Text('< $_pocketLabel >', style: Gb.text(size: 8)),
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
                    ? Data.string('pause_pocket_empty', 'Bolso vazio.')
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
          SizedBox(width: 8, child: sel ? const PixelCursor(size: 7) : null),
          PixelImage(item.iconAsset, size: 12),
          const SizedBox(width: 3),
          Expanded(
            child: AutoFitText(
              '${item.name.toUpperCase()}  x${s.itemCount(id)}',
              style: Gb.text(size: 7.5),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _flyScreen() {
    final targets = _flyTargets;
    final selected = targets.isEmpty ? null : targets[_cursor];
    final cursor = selected == null ? null : TownMap.pointFor(selected.mapId);
    return Positioned.fill(
      bottom: _msg.isNotEmpty ? 24 : 0,
      child: Stack(children: [
        Positioned.fill(child: TownMapView(cursor: cursor)),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: Container(
            color: Gb.bg,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            child: Text(Data.string('pause_fly_title', 'VOAR PARA'),
                style: Gb.text(size: 8)),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            color: Gb.bg,
            padding: const EdgeInsets.fromLTRB(2, 1, 2, 1),
            child: Wrap(
              spacing: 2,
              runSpacing: 0,
              children: [
                for (var i = 0; i < targets.length; i++)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      setState(() => _cursor = i);
                      _select(i);
                    },
                    child: Container(
                      color: i == _cursor ? Gb.shade : null,
                      padding: const EdgeInsets.symmetric(horizontal: 1),
                      child: Text(
                        Maps.get(targets[i].mapId).name.toUpperCase(),
                        style: Gb.text(size: 6.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ]),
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
                      child: i == _cursor ? const PixelCursor(size: 7) : null),
                  Expanded(
                    child: AutoFitText(
                      Data.moves[tms[i].move]!.name.toUpperCase(),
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
                  '${cr.moves[i].move.name}  ${cr.moves[i].pp}/${cr.moves[i].maxPp}',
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

  Widget _ppSlotScreen() {
    final cr = s.team[_ppTarget];
    return Positioned.fill(
      bottom: _msg.isNotEmpty ? 24 : 0,
      child: GbBox(
        padding: const EdgeInsets.all(4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
              Data.format(
                'ppup_which_move',
                {'name': cr.name},
                'Aumentar o PP de ${cr.name}.',
              ),
              style: Gb.text(size: 7.5)),
          const SizedBox(height: 3),
          for (var i = 0; i < cr.moves.length; i++)
            MenuRow(
              label:
                  '${cr.moves[i].move.name}  ${cr.moves[i].pp}/${cr.moves[i].maxPp}'
                  '${cr.moves[i].canPpUp ? '' : ' MAX'}',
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

  Widget _cardScreen() {
    return Positioned.fill(child: TrainerCardView(state: s));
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
                palette: cr.spritePalette,
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: TypeBadge(cr.type, fontSize: 6),
              ),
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
              Row(children: [
                Expanded(
                  child: AutoFitText(creatureLine(cr), style: Gb.text(size: 9)),
                ),
                if (cr.shiny)
                  Text('★',
                      style: Gb.text(size: 8, color: const Color(0xFFE0A000))),
                Text(
                  statusLabel(cr.status),
                  style: Gb.text(
                    size: 7,
                    color: cr.status == Status.none ? Gb.mid : Gb.ink,
                  ),
                ),
              ]),
              HpBar(fraction: cr.hp / cr.maxHp, width: 50),
              Text('${cr.hp}/${cr.maxHp}', style: Gb.text(size: 7)),
              AutoFitText(
                Data.format(
                  'summary_ot_id',
                  {
                    'ot': s.playerName.toUpperCase(),
                    'id': s.trainerId.toString().padLeft(5, '0'),
                  },
                  'OT: ${s.playerName.toUpperCase()}  '
                      'IDNo.${s.trainerId.toString().padLeft(5, '0')}',
                ),
                style: Gb.text(size: 6.5),
              ),
              const SizedBox(height: 2),
              Text(
                  '${Data.string('stat_attack', 'ATQ')} ${cr.attack}  '
                  '${Data.string('stat_defense', 'DEF')} ${cr.defense}',
                  style: Gb.text(size: 7.5)),
              Text(
                  '${Data.string('stat_speed', 'VEL')} ${cr.speed}  '
                  '${Data.string('stat_special', 'ESP')} ${cr.special}',
                  style: Gb.text(size: 7.5)),
              const SizedBox(height: 3),
              for (final m in cr.moves)
                Row(children: [
                  Expanded(
                    child: AutoFitText('${m.move.name} ${m.pp}/${m.maxPp}',
                        style: Gb.text(size: 7)),
                  ),
                  const SizedBox(width: 2),
                  TypeBadge(m.move.type, fontSize: 5),
                ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
