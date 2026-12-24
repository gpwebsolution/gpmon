/// PC de armazenamento: depositar, retirar, trocar caixa e soltar.
library;

import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/input.dart';
import '../game/models.dart';
import '../game/pc_logic.dart';
import 'gb.dart';
import 'fx/palette.dart';
import 'fx/red_font.dart';

enum _PcPhase { menu, team, box, browse, confirm, done }

class PcOverlay extends StatefulWidget {
  final GameController ctrl;
  const PcOverlay({super.key, required this.ctrl});

  @override
  State<PcOverlay> createState() => _PcOverlayState();
}

class _PcOverlayState extends State<PcOverlay> {
  late final PcLogic _logic = PcLogic(widget.ctrl.state);

  _PcPhase _phase = _PcPhase.menu;
  int _cursor = 0;
  int _confirmStage = 1;
  String _message = '';

  GameController get c => widget.ctrl;
  GameState get s => c.state;

  List<String> get _menu => [
        Data.string('pc_withdraw', 'RETIRAR'),
        Data.string('pc_deposit', 'DEPOSITAR'),
        Data.string('pc_release', 'SOLTAR'),
        Data.string('pc_move_box', 'TROCAR CAIXA'),
        Data.string('exit', 'SAIR'),
      ];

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

  // Encaminha cada botão conforme a fase do PC.
  void _onBtn(Btn b) {
    switch (_phase) {
      case _PcPhase.menu:
        _menuInput(b);
      case _PcPhase.team:
        _itemInput(b, s.team.length, _deposit);
      case _PcPhase.box:
        _itemInput(b, _logic.currentBox.length, _boxAction);
      case _PcPhase.browse:
        _browseInput(b);
      case _PcPhase.confirm:
        _confirmInput(b);
      case _PcPhase.done:
        if (b == Btn.a || b == Btn.b) {
          AudioService.instance.sfx('sfx_select');
          setState(() {
            _phase = _PcPhase.menu;
            _cursor = 0;
            _message = '';
          });
        }
    }
  }

  // Move o menu principal e abre a opção escolhida.
  void _menuInput(Btn b) {
    if (b == Btn.up || b == Btn.down) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() {
        _cursor =
            (_cursor + (b == Btn.up ? -1 : 1) + _menu.length) % _menu.length;
        _message = '';
      });
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      c.closePc();
      return;
    }
    if (b != Btn.a) return;
    AudioService.instance.sfx('sfx_select');
    switch (_cursor) {
      case 0:
        if (!_logic.hasAnyBoxItem) {
          _error('As caixas estão vazias.');
          return;
        }
        setState(() {
          _releaseMode = false;
          _phase = _PcPhase.box;
          _cursor = 0;
          _message = '';
        });
      case 1:
        setState(() {
          _phase = _PcPhase.team;
          _cursor = 0;
          _message = '';
        });
      case 2:
        if (!_logic.hasAnyBoxItem) {
          _error('Não há POKéMON para soltar.');
          return;
        }
        setState(() {
          _releaseMode = true;
          _phase = _PcPhase.box;
          _cursor = 0;
          _message = '';
        });
      case 3:
        setState(() {
          _phase = _PcPhase.browse;
          _message = '';
        });
      case 4:
        c.closePc();
    }
  }

  void _error(String message) {
    AudioService.instance.sfx('sfx_menu_error');
    setState(() => _message = message);
  }

  // Navega por itens e confirma ou volta ao menu.
  void _itemInput(Btn b, int length, void Function(int) onSelect) {
    if (b == Btn.up || b == Btn.down) {
      if (length == 0) return;
      AudioService.instance.sfx('sfx_cursor');
      setState(() {
        _cursor = (_cursor + (b == Btn.up ? -1 : 1) + length) % length;
        _message = '';
      });
      return;
    }
    if (b == Btn.left || b == Btn.right) {
      if (_phase == _PcPhase.box) _changeBox(b == Btn.left ? -1 : 1);
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      setState(() {
        _phase = _PcPhase.menu;
        _cursor = 0;
        _message = '';
      });
      return;
    }
    if (b == Btn.a) onSelect(_cursor);
  }

  void _browseInput(Btn b) {
    if (b == Btn.left || b == Btn.right) {
      _changeBox(b == Btn.left ? -1 : 1);
      return;
    }
    if (b == Btn.a || b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      setState(() {
        _phase = _PcPhase.menu;
        _cursor = 0;
        _message = '';
      });
    }
  }

  void _changeBox(int delta) {
    AudioService.instance.sfx('sfx_swap');
    final r = _logic.switchBox(delta);
    setState(() {
      _message = r.message;
      _cursor = 0;
    });
  }

  // Deposita o Pokémon escolhido e mostra o resultado.
  void _deposit(int index) {
    final r = _logic.deposit(index);
    AudioService.instance.sfx(r.ok ? 'sfx_pc_exchange' : 'sfx_menu_error');
    setState(() {
      _message = r.message;
      _phase = r.ok ? _PcPhase.menu : _PcPhase.team;
      _cursor = 0;
    });
  }

  // Retira da caixa ou inicia a confirmação de soltar.
  void _boxAction(int index) {
    if (_releaseMode) {
      AudioService.instance.sfx('sfx_select');
      setState(() {
        _phase = _PcPhase.confirm;
        _confirmStage = 1;
      });
      return;
    }
    final r = _logic.withdraw(index);
    AudioService.instance.sfx(r.ok ? 'sfx_pc_exchange' : 'sfx_menu_error');
    setState(() {
      _message = r.message;
      _phase = r.ok ? _PcPhase.menu : _PcPhase.box;
      _cursor = 0;
    });
  }

  bool _releaseMode = false;

  void _confirmInput(Btn b) {
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      setState(() => _phase = _PcPhase.box);
      return;
    }
    if (b != Btn.a) return;
    if (_confirmStage == 1) {
      AudioService.instance.sfx('sfx_select');
      setState(() => _confirmStage = 2);
      return;
    }
    final r = _logic.release(_cursor);
    AudioService.instance.sfx(r.ok ? 'sfx_shrink' : 'sfx_menu_error');
    setState(() {
      _phase = r.ok ? _PcPhase.done : _PcPhase.box;
      _message = r.message;
      _cursor = 0;
    });
  }

  @override
  // Monta o painel do PC e a mensagem temporária.
  Widget build(BuildContext context) {
    return GbScaled(
      child: Stack(children: [
        Positioned.fill(
          bottom: _message.isNotEmpty ? 26 : 0,
          child: GbBox(
            padding: const EdgeInsets.fromLTRB(4, 3, 4, 3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _header(),
                Divider(
                  height: 7,
                  thickness: 1,
                  color: PaletteService.colorOf(context, Gb.mid),
                ),
                Expanded(child: _body()),
              ],
            ),
          ),
        ),
        if (_message.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 24,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _onBtn(Btn.a),
              child: GbBox(
                padding: const EdgeInsets.fromLTRB(5, 4, 5, 2),
                child: RedText(_message, style: Gb.text(size: 8)),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _header() {
    return Row(children: [
      RedText(Data.string('pc_title', 'PC'), style: Gb.text(size: 9)),
      const Spacer(),
      RedText(
          Data.format(
            'pc_box',
            {
              'number': '${_logic.currentBoxNumber}',
              'total': '${_logic.boxCount}',
            },
            'CAIXA ${_logic.currentBoxNumber}/${_logic.boxCount}',
          ),
          style: Gb.text(size: 7.5)),
    ]);
  }

  Widget _body() {
    switch (_phase) {
      case _PcPhase.menu:
        return _menuBody();
      case _PcPhase.team:
        return _teamBody();
      case _PcPhase.box:
        return _boxBody();
      case _PcPhase.browse:
        return _boxBody(browse: true);
      case _PcPhase.confirm:
        return _confirmBody();
      case _PcPhase.done:
        return Center(
          child: RedText(_message,
              textAlign: TextAlign.center, style: Gb.text(size: 9)),
        );
    }
  }

  Widget _menuBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 2),
        for (var i = 0; i < _menu.length; i++)
          MenuRow(
            label: _menu[i],
            selected: i == _cursor,
            height: 14,
            onTap: () {
              setState(() => _cursor = i);
              _onBtn(Btn.a);
            },
          ),
        const Spacer(),
        RedText(
            Data.format(
              'pc_counts',
              {'team': '${s.team.length}', 'stored': '${_logic.totalStored}'},
              'Equipe: ${s.team.length}/6   Guardados: ${_logic.totalStored}',
            ),
            style: Gb.text(size: 7, color: Gb.mid)),
      ],
    );
  }

  Widget _teamBody() {
    if (s.team.isEmpty) {
      return Center(
          child: RedText(Data.string('pc_team_empty', 'Sua equipe está vazia.'),
              style: Gb.text(size: 8)));
    }
    final start = _windowStart(s.team.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RedText(Data.string('pc_deposit_who', 'DEPOSITAR QUEM?'),
            style: Gb.text(size: 8)),
        for (var i = start; i < s.team.length && i < start + 5; i++)
          _creatureRow(s.team[i], i),
        const Spacer(),
        RedText(Data.string('pc_back', 'B: voltar'),
            style: Gb.text(size: 7, color: Gb.mid)),
      ],
    );
  }

  Widget _boxBody({bool browse = false}) {
    final box = _logic.currentBox;
    if (box.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _boxTitle(),
          const Spacer(),
          Center(
              child: RedText(Data.string('pc_box_empty', 'Caixa vazia.'),
                  style: Gb.text(size: 8))),
          const Spacer(),
          RedText(
              browse
                  ? Data.string('pc_switch_box_short', '←→ trocar   B: voltar')
                  : Data.string('pc_back', 'B: voltar'),
              style: Gb.text(size: 7, color: Gb.mid)),
        ],
      );
    }
    final start = _windowStart(box.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _boxTitle(),
        for (var i = start; i < box.length && i < start + 5; i++)
          _creatureRow(box[i], i),
        const Spacer(),
        RedText(
          browse
              ? Data.string('pc_switch_box', '←→ trocar caixa   B: voltar')
              : Data.string('pc_switch_box_short', '←→ trocar   B: voltar'),
          style: Gb.text(size: 7, color: Gb.mid),
        ),
      ],
    );
  }

  Widget _boxTitle() {
    final mode = _releaseMode
        ? Data.string('pc_release', 'SOLTAR')
        : Data.string('pc_withdraw', 'RETIRAR');
    return Row(children: [
      RedText(
        '$mode  ${Data.format(
          'pc_box_short',
          {'number': '${_logic.currentBoxNumber}'},
          'CAIXA ${_logic.currentBoxNumber}',
        )}',
        style: Gb.text(size: 8),
      ),
      const Spacer(),
      RedText('${_logic.currentBox.length}/${_logic.boxSize}',
          style: Gb.text(size: 7)),
    ]);
  }

  int _windowStart(int length) =>
      (_cursor - 2).clamp(0, (length - 5).clamp(0, length));

  // Desenha uma linha com sprite, nome e vida.
  Widget _creatureRow(Creature cr, int index) {
    final sel = index == _cursor;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() => _cursor = index);
        if (_phase == _PcPhase.team) {
          _deposit(index);
        } else {
          _boxAction(index);
        }
      },
      child: Container(
        height: 16,
        color: sel ? PaletteService.colorOf(context, Gb.shade) : null,
        child: Row(children: [
          SizedBox(width: 8, child: sel ? const PixelCursor(size: 7) : null),
          PixelImage(cr.species.iconAsset, size: 16, palette: cr.spritePalette),
          const SizedBox(width: 3),
          Expanded(
            child: AutoFitText(
              '${cr.name.toUpperCase()} Nv${cr.level}',
              style: Gb.text(size: 7.5),
              color: cr.fainted ? Gb.mid : Gb.ink,
            ),
          ),
          RedText('${cr.hp}/${cr.maxHp}', style: Gb.text(size: 6.5)),
        ]),
      ),
    );
  }

  Widget _confirmBody() {
    final box = _logic.currentBox;
    final cr = _cursor < box.length ? box[_cursor] : null;
    final name = cr?.name ?? '?';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RedText(
          Data.format(
            'pc_release_confirm',
            {'name': name.toUpperCase()},
            'SOLTAR ${name.toUpperCase()}?',
          ),
          style: Gb.text(size: 9),
        ),
        const SizedBox(height: 5),
        RedText(
          _confirmStage == 1
              ? Data.string(
                  'pc_release_warn1',
                  'Ele sairá da caixa e não poderá voltar.',
                )
              : Data.string(
                  'pc_release_warn2',
                  'Tem certeza? Esta ação é definitiva!',
                ),
          style: Gb.text(size: 8),
        ),
        const Spacer(),
        RedText(
            _confirmStage == 1
                ? Data.string('pc_continue', 'A: continuar   B: voltar')
                : Data.string('pc_release_go', 'A: soltar   B: voltar'),
            style: Gb.text(size: 7, color: Gb.mid)),
      ],
    );
  }
}
