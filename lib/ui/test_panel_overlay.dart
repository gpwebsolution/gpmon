/// Painel de QA do Modo Teste: teleporte, criaturas, itens, flags e estáticos.
library;

import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/input.dart';
import '../game/maps.dart';
import '../game/test_mode_logic.dart';
import 'gb.dart';
import 'fx/palette.dart';
import 'fx/red_font.dart';

enum _TestPage { menu, teleport, spawn, wild }

class TestPanelOverlay extends StatefulWidget {
  final GameController ctrl;
  const TestPanelOverlay({super.key, required this.ctrl});

  @override
  State<TestPanelOverlay> createState() => _TestPanelOverlayState();
}

class _TestPanelOverlayState extends State<TestPanelOverlay> {
  static const int _visibleRows = 6;

  // Lista as ações disponíveis no menu principal.
  static const List<(String, String)> _menuActions = [
    ('test_teleport', 'TELEPORTE'),
    ('test_spawn', 'GERAR POKéMON'),
    ('test_wild', 'ENCONTRO SELVAGEM'),
    ('test_items', 'DAR ITENS + TMs/HMs'),
    ('test_boost', 'INSÍGNIAS + DINHEIRO'),
    ('test_dex', 'COMPLETAR GPDEX'),
    ('test_flags', 'MARCAR FLAGS'),
    ('test_reset', 'RESETAR ESTÁTICOS'),
    ('test_exit', 'SAIR'),
  ];

  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  _TestPage _page = _TestPage.menu;
  int _cursor = 0;
  String _query = '';
  String _msg = '';

  GameController get c => widget.ctrl;

  @override
  void initState() {
    super.initState();
    c.input.push(_onBtn);
    _searchFocus.addListener(_onSearchFocus);
  }

  @override
  void dispose() {
    c.textEntryActive = false;
    _searchFocus.removeListener(_onSearchFocus);
    _searchFocus.dispose();
    _searchCtrl.dispose();
    c.input.remove(_onBtn);
    super.dispose();
  }

  void _onSearchFocus() {
    if (!mounted) return;
    c.textEntryActive = _searchFocus.hasFocus;
    setState(() {});
  }

  String _t(String key, String fallback) => Data.string(key, fallback);

  String _fold(String value) {
    const from = 'áàâãäéèêëíìîïóòôõöúùûüç';
    const to = 'aaaaaeeeeiiiiooooouuuuc';
    final out = StringBuffer();
    for (final rune in value.toLowerCase().runes) {
      final ch = String.fromCharCode(rune);
      final index = from.indexOf(ch);
      out.write(index >= 0 ? to[index] : ch);
    }
    return out.toString();
  }

  List<MapDef> get _mapItems => testMapsFor(_query);

  List<Species> get _speciesItems {
    final q = _fold(_query).trim();
    final all = Data.species.values.where((sp) {
      if (q.isEmpty) return true;
      final blob = _fold('${sp.id} ${sp.name} #${sp.dex}');
      return blob.contains(q);
    }).toList()
      ..sort((a, b) => a.dex.compareTo(b.dex));
    return all;
  }

  int get _itemCount => switch (_page) {
        _TestPage.menu => _menuActions.length,
        _TestPage.teleport => _mapItems.length,
        _TestPage.spawn || _TestPage.wild => _speciesItems.length,
      };

  // Navega e confirma ações conforme a página atual.
  void _onBtn(Btn b) {
    if (_page == _TestPage.menu) {
      if (b == Btn.up || b == Btn.down) {
        AudioService.instance.sfx('sfx_cursor');
        setState(() {
          final n = _menuActions.length;
          _cursor = (_cursor + (b == Btn.up ? -1 : 1) + n) % n;
          _msg = '';
        });
      } else if (b == Btn.b) {
        AudioService.instance.sfx('sfx_cancel');
        c.closeTestPanel();
      } else if (b == Btn.a) {
        AudioService.instance.sfx('sfx_select');
        _menuAction(_cursor);
      }
      return;
    }
    final n = _itemCount;
    if (b == Btn.up || b == Btn.down) {
      if (n == 0) return;
      AudioService.instance.sfx('sfx_cursor');
      setState(() {
        _cursor = (_cursor + (b == Btn.up ? -1 : 1) + n) % n;
      });
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      _backToMenu();
      return;
    }
    if (b == Btn.a && n > 0) {
      AudioService.instance.sfx('sfx_select');
      _choose(_cursor);
    }
  }

  // Volta ao menu e limpa a busca e a mensagem.
  void _backToMenu() {
    _searchFocus.unfocus();
    c.textEntryActive = false;
    setState(() {
      _page = _TestPage.menu;
      _cursor = 0;
      _query = '';
      _msg = '';
    });
    _searchCtrl.clear();
  }

  void _openList(_TestPage page) {
    _searchFocus.unfocus();
    c.textEntryActive = false;
    _searchCtrl.clear();
    setState(() {
      _page = page;
      _cursor = 0;
      _query = '';
      _msg = '';
    });
  }

  // Executa a ação escolhida no menu principal.
  void _menuAction(int i) {
    switch (i) {
      case 0:
        _openList(_TestPage.teleport);
      case 1:
        _openList(_TestPage.spawn);
      case 2:
        _openList(_TestPage.wild);
      case 3:
        setState(() => _msg = c.testGiveAllItems());
      case 4:
        setState(() => _msg = c.testMaxMoneyAndBadges());
      case 5:
        setState(() => _msg = c.testCompleteDex());
      case 6:
        setState(() => _msg = c.testApplyStoryFlags());
      case 7:
        setState(() => _msg = c.testResetStaticEncounters());
      case 8:
        c.closeTestPanel();
    }
  }

  // Aplica a escolha conforme a lista aberta.
  void _choose(int i) {
    _searchFocus.unfocus();
    c.textEntryActive = false;
    switch (_page) {
      case _TestPage.menu:
        _menuAction(i);
      case _TestPage.teleport:
        final maps = _mapItems;
        if (i >= maps.length) return;
        c.testTeleportTo(maps[i].id);
      case _TestPage.spawn:
        final species = _speciesItems;
        if (i >= species.length) return;
        final msg = c.testGenerateCreature(species[i].id);
        setState(() => _msg = msg);
      case _TestPage.wild:
        final species = _speciesItems;
        if (i >= species.length) return;
        c.testSpawnWild(species[i].id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: GbScaled(
        child: GbBox(
          padding: const EdgeInsets.fromLTRB(4, 3, 4, 3),
          child: _page == _TestPage.menu ? _menuBody() : _listBody(),
        ),
      ),
    );
  }

  Widget _menuBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          RedText(
            _t('test_title', 'MODO TESTE'),
            style: Gb.text(size: 9, color: const Color(0xFFC02020)),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: AutoFitText(
              _t('test_warning', 'QA — SAVE MARCADO'),
              alignment: Alignment.centerRight,
              style: Gb.text(size: 5.5, color: Gb.mid),
            ),
          ),
        ]),
        const SizedBox(height: 1),
        for (var i = 0; i < _menuActions.length; i++)
          MenuRow(
            label: _t(_menuActions[i].$1, _menuActions[i].$2),
            selected: i == _cursor,
            height: 10.5,
            onTap: () {
              AudioService.instance.sfx('sfx_select');
              setState(() => _cursor = i);
              _menuAction(i);
            },
          ),
        const Spacer(),
        if (_msg.isNotEmpty)
          AutoFitText(
            _msg,
            style: Gb.text(size: 6.5, color: const Color(0xFF1A6428)),
          ),
        RedText(
          _t('test_menu_hint', 'A ESCOLHE  B FECHA'),
          style: Gb.text(size: 5.5, color: Gb.mid),
        ),
      ],
    );
  }

  // Monta a lista com campo de busca e rolagem.
  Widget _listBody() {
    final title = switch (_page) {
      _TestPage.teleport => _t('test_teleport_title', 'TELEPORTE'),
      _TestPage.spawn => _t('test_spawn_title', 'GERAR POKéMON'),
      _TestPage.wild => _t('test_wild_title', 'ENCONTRO SELVAGEM'),
      _TestPage.menu => '',
    };
    final count = _itemCount;
    final start =
        (_cursor - 2).clamp(0, (count - _visibleRows).clamp(0, count));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Expanded(child: AutoFitText(title, style: Gb.text(size: 8.5))),
          const SizedBox(width: 4),
          RedText(
            count == 0 ? '0' : '${_cursor + 1}/$count',
            style: Gb.text(size: 6, color: Gb.mid),
          ),
        ]),
        Container(
          height: 15,
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: PaletteService.colorOf(context, Gb.shade),
            border: Border.all(
              color: PaletteService.colorOf(context, Gb.ink),
              width: 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: TextField(
            controller: _searchCtrl,
            focusNode: _searchFocus,
            style: Gb.text(size: 7).copyWith(
              color: PaletteService.colorOf(context, Gb.ink),
            ),
            cursorColor: PaletteService.colorOf(context, Gb.ink),
            cursorWidth: 1,
            decoration: InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              hintText: _t('test_search', 'BUSCAR (PT/EN)'),
              hintStyle: Gb.text(size: 6.5).copyWith(
                color: PaletteService.colorOf(context, Gb.mid),
              ),
            ),
            onTap: () => c.textEntryActive = true,
            onChanged: (value) => setState(() {
              _query = value;
              _cursor = 0;
              _msg = '';
            }),
          ),
        ),
        const SizedBox(height: 1),
        if (count == 0)
          SizedBox(
            height: 70,
            child: Center(
              child: RedText(
                _t('test_no_results', 'Nada encontrado.'),
                style: Gb.text(size: 7, color: Gb.mid),
              ),
            ),
          )
        else
          SizedBox(
            height: _visibleRows * 12.0,
            child: Column(children: [
              for (var i = start; i < count && i < start + _visibleRows; i++)
                MenuRow(
                  label: _rowLabel(i),
                  selected: i == _cursor,
                  height: 12,
                  onTap: () {
                    AudioService.instance.sfx('sfx_select');
                    setState(() => _cursor = i);
                    _choose(i);
                  },
                ),
            ]),
          ),
        const Spacer(),
        if (_msg.isNotEmpty)
          AutoFitText(
            _msg,
            style: Gb.text(size: 6.5, color: const Color(0xFF1A6428)),
          ),
        RedText(
          _t('test_list_hint', 'A ESCOLHE  B VOLTA  TOQUE BUSCA'),
          style: Gb.text(size: 5.5, color: Gb.mid),
        ),
      ],
    );
  }

  String _rowLabel(int i) {
    switch (_page) {
      case _TestPage.teleport:
        final m = _mapItems[i];
        final pt = testMapNamePt(m);
        return pt == m.name ? pt : '$pt / ${m.name}';
      case _TestPage.spawn:
      case _TestPage.wild:
        final sp = _speciesItems[i];
        final num = sp.dex > 0 ? sp.dex.toString().padLeft(3, '0') : '---';
        final level = _t('test_level', 'Nv50');
        return '#$num ${sp.name.toUpperCase()}  $level';
      case _TestPage.menu:
        return '';
    }
  }
}
