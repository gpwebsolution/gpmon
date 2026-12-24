/// GPDex: lista de espécies vistas/capturadas e ficha detalhada.
library;

import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/dex_logic.dart';
import '../game/town_map.dart';
import '../game/input.dart';
import 'fx/creature_sprite.dart';
import 'fx/palette.dart';
import 'gb.dart';
import 'town_map_view.dart';
import 'fx/red_font.dart';

class DexOverlay extends StatefulWidget {
  final GameController ctrl;
  final String? initialSpecies;
  const DexOverlay({super.key, required this.ctrl, this.initialSpecies});

  @override
  State<DexOverlay> createState() => _DexOverlayState();
}

class _DexOverlayState extends State<DexOverlay> {
  bool _detail = false;
  bool _showArea = false;
  int _cursor = 0;

  GameController get c => widget.ctrl;

  List<DexEntry> get _allEntries => buildDex(c.state);
  List<DexEntry> get _entries => _allEntries;

  // Abre direto na ficha se uma espécie foi pedida.
  @override
  void initState() {
    super.initState();
    final species = widget.initialSpecies;
    if (species != null) {
      final index = _entries.indexWhere((e) => e.species.id == species);
      if (index >= 0) {
        _cursor = index;
        _detail = true;
      }
    }
    c.input.push(_onBtn);
  }

  @override
  void dispose() {
    c.input.remove(_onBtn);
    super.dispose();
  }

  // Controla navegação, ficha e som dos Pokémon.
  void _onBtn(Btn b) {
    final entries = _entries;
    if (_detail) {
      if (b == Btn.a) {
        if (entries.isNotEmpty) {
          final i = _cursor.clamp(0, entries.length - 1);
          AudioService.instance.cry(entries[i].species.id);
        }
        return;
      }
      if (b == Btn.left || b == Btn.right) {
        AudioService.instance.sfx('sfx_cursor');
        setState(() => _showArea = !_showArea);
        return;
      }
      if (b == Btn.b) {
        AudioService.instance.sfx('sfx_cancel');
        setState(() {
          _detail = false;
          _showArea = false;
        });
      }
      return;
    }
    if (entries.isEmpty) {
      if (b == Btn.b) {
        AudioService.instance.sfx('sfx_cancel');
        c.closeDex();
      }
      return;
    }
    if (b == Btn.up || b == Btn.down) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() {
        _cursor = (_cursor + (b == Btn.up ? -1 : 1) + entries.length) %
            entries.length;
      });
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      c.closeDex();
      return;
    }
    if (b == Btn.a) {
      AudioService.instance.sfx('sfx_select');
      setState(() {
        _detail = true;
        _showArea = false;
      });
      final i = _cursor.clamp(0, entries.length - 1);
      AudioService.instance.cry(entries[i].species.id);
    }
  }

  @override
  // Mostra a lista ou a ficha detalhada.
  Widget build(BuildContext context) {
    return GbScaled(
      child: GbBox(
        padding: const EdgeInsets.fromLTRB(4, 3, 4, 3),
        child: _detail ? _detailBody() : _listBody(),
      ),
    );
  }

  // Monta a lista de espécies com contagem vistas e capturadas.
  Widget _listBody() {
    final entries = _entries;
    final all = _allEntries;
    final seen = all.where((e) => e.seen).length;
    final caught = all.where((e) => e.caught).length;
    final start =
        (_cursor - 2).clamp(0, (entries.length - 5).clamp(0, entries.length));
    final visible = entries.skip(start).take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          RedText(Data.string('dex_title', 'GPDEX'), style: Gb.text(size: 9)),
          const Spacer(),
          Flexible(
            child: AutoFitText(
              Data.format(
                'dex_counts',
                {'seen': '$seen', 'caught': '$caught'},
                'VISTOS $seen  CAPT. $caught',
              ),
              align: TextAlign.right,
              alignment: Alignment.centerRight,
              style: Gb.text(size: 7),
            ),
          ),
        ]),
        Divider(
          height: 6,
          thickness: 1,
          color: PaletteService.colorOf(context, Gb.mid),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < visible.length; i++)
                _listRow(visible[i], start + i),
            ],
          ),
        ),
        RedText(Data.string('dex_hint', 'A: ficha   B: sair'),
            style: Gb.text(size: 7, color: Gb.mid)),
      ],
    );
  }

  Widget _listRow(DexEntry e, int index) {
    final sel = index == _cursor;
    final name = e.seen ? e.species.name.toUpperCase() : '-----';
    final color = e.caught ? Gb.ink : Gb.mid;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        setState(() {
          _cursor = index;
          _detail = true;
        });
        AudioService.instance.cry(e.species.id);
      },
      child: Container(
        height: 16,
        color: sel ? PaletteService.colorOf(context, Gb.shade) : null,
        child: Row(children: [
          SizedBox(width: 8, child: sel ? const PixelCursor(size: 7) : null),
          SizedBox(
            width: 16,
            height: 16,
            child: e.seen
                ? PixelImage(e.species.iconAsset,
                    size: 16, palette: e.species.palette)
                : Center(
                    child: RedText('?', style: Gb.text(size: 9, color: Gb.mid)),
                  ),
          ),
          const SizedBox(width: 2),
          Expanded(
            child: AutoFitText(name, style: Gb.text(size: 8), color: color),
          ),
        ]),
      ),
    );
  }

  // Monta a ficha com sprite, tipos e medidas.
  Widget _detailBody() {
    final entries = _entries;
    if (entries.isEmpty) return const SizedBox.shrink();
    final e = entries[_cursor.clamp(0, entries.length - 1)];
    final sp = e.species;
    final area = TownMap.areaFor(sp.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          RedText('№${e.label}', style: Gb.text(size: 8)),
          const Spacer(),
          RedText(
              e.caught
                  ? Data.string('dex_captured', 'CAPTURADO')
                  : Data.string('dex_seen', 'VISTO'),
              style: Gb.text(size: 7, color: Gb.mid)),
        ]),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            width: 58,
            child: Column(children: [
              e.seen
                  ? CreatureSprite(
                      asset: sp.frontAsset, size: 56, palette: sp.palette)
                  : Container(
                      width: 56,
                      height: 56,
                      alignment: Alignment.center,
                      child: RedText('?', style: Gb.text(size: 28)),
                    ),
              AutoFitText(
                sp.name.toUpperCase(),
                align: TextAlign.center,
                alignment: Alignment.center,
                style: Gb.text(size: 8),
              ),
            ]),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final t in sp.types)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 1),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TypeBadge(t, fontSize: 5),
                    ),
                  ),
                const SizedBox(height: 2),
                AutoFitText(
                    Data.format(
                      'dex_category',
                      {'value': sp.category},
                      'Categoria: ${sp.category}',
                    ),
                    style: Gb.text(size: 7)),
                AutoFitText(
                    Data.format(
                      'dex_height',
                      {'value': sp.height.toStringAsFixed(1)},
                      'Altura: ${sp.height.toStringAsFixed(1)} m',
                    ),
                    style: Gb.text(size: 7)),
                AutoFitText(
                    Data.format(
                      'dex_weight',
                      {'value': sp.weight.toStringAsFixed(1)},
                      'Peso: ${sp.weight.toStringAsFixed(1)} kg',
                    ),
                    style: Gb.text(size: 7)),
              ],
            ),
          ),
        ]),
        const SizedBox(height: 2),
        Expanded(child: _detailBodySection(e, sp, area)),
        RedText(
          Data.string('dex_cry_hint', 'A: cry  < >: área  B: voltar'),
          style: Gb.text(size: 7, color: Gb.mid),
        ),
      ],
    );
  }

  Widget _detailBodySection(DexEntry e, Species sp, List<TownMapPoint> area) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          GestureDetector(
            onTap: () {
              AudioService.instance.sfx('sfx_cursor');
              setState(() => _showArea = !_showArea);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color:
                    _showArea ? PaletteService.colorOf(context, Gb.ink) : null,
                border: Border.all(
                  color: PaletteService.colorOf(context, Gb.mid),
                  width: 1,
                ),
              ),
              child: RedText(
                Data.string('dex_area_button', 'ÁREA'),
                style: Gb.text(
                  size: 6,
                  color: _showArea ? Gb.bg : Gb.mid,
                ),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 1),
        Expanded(
          child: _showArea ? _areaPage(area) : _descriptionPage(e, sp, area),
        ),
      ],
    );
  }

  // Mostra o mapa com os locais onde a espécie aparece.
  Widget _areaPage(List<TownMapPoint> area) {
    if (area.isEmpty) {
      return RedText(
        Data.string('dex_area_unknown', 'ÁREA DESCONHECIDA'),
        style: Gb.text(size: 6, color: Gb.mid),
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) => Center(
        child: TownMapView(
          nests: area,
          height: constraints.maxHeight.clamp(24.0, 56.0),
        ),
      ),
    );
  }

  // Exibe o texto da Pokédex ou aviso de desconhecido.
  Widget _descriptionPage(DexEntry e, Species sp, List<TownMapPoint> area) {
    final text = e.seen
        ? sp.description
        : Data.string(
            'dex_unknown',
            'Ainda não há dados sobre este POKéMON.',
          );
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: constraints.maxWidth,
                child: RedText(text, style: Gb.text(size: 7)),
              ),
            ),
          ),
          if (area.isEmpty)
            RedText(
              Data.string('dex_area_unknown', 'ÁREA DESCONHECIDA'),
              style: Gb.text(size: 6, color: Gb.mid),
            ),
        ],
      ),
    );
  }
}
