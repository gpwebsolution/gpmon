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
import 'gb.dart';
import 'town_map_view.dart';

class DexOverlay extends StatefulWidget {
  final GameController ctrl;
  const DexOverlay({super.key, required this.ctrl});

  @override
  State<DexOverlay> createState() => _DexOverlayState();
}

class _DexOverlayState extends State<DexOverlay> {
  bool _detail = false;
  int _cursor = 0;

  GameController get c => widget.ctrl;

  List<DexEntry> get _entries => buildDex(c.state);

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

  void _onBtn(Btn b) {
    final entries = _entries;
    if (_detail) {
      if (b == Btn.a) {
        if (entries.isNotEmpty) {
          AudioService.instance.cry(entries[_cursor].species.id);
        }
        return;
      }
      if (b == Btn.b) {
        AudioService.instance.sfx('sfx_cancel');
        setState(() => _detail = false);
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
      setState(() => _detail = true);
      AudioService.instance.cry(entries[_cursor].species.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GbScaled(
      child: GbBox(
        padding: const EdgeInsets.fromLTRB(4, 3, 4, 3),
        child: _detail ? _detailBody() : _listBody(),
      ),
    );
  }

  Widget _listBody() {
    final entries = _entries;
    final seen = entries.where((e) => e.seen).length;
    final caught = entries.where((e) => e.caught).length;
    final start =
        (_cursor - 2).clamp(0, (entries.length - 5).clamp(0, entries.length));
    final visible = entries.skip(start).take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Text(Data.string('dex_title', 'GPDEX'), style: Gb.text(size: 9)),
          const Spacer(),
          Text(
            Data.format(
              'dex_counts',
              {'seen': '$seen', 'caught': '$caught'},
              'VISTOS $seen  CAPT. $caught',
            ),
            style: Gb.text(size: 7),
          ),
        ]),
        const Divider(height: 6, thickness: 1, color: Gb.mid),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < visible.length; i++)
                _listRow(visible[i], start + i),
            ],
          ),
        ),
        Text(Data.string('dex_hint', 'A: ficha   B: sair'),
            style: Gb.text(size: 7, color: Gb.mid)),
      ],
    );
  }

  Widget _listRow(DexEntry e, int index) {
    final sel = index == _cursor;
    final mark = switch (e.status) {
      DexStatus.caught => '●',
      DexStatus.seen => '○',
      DexStatus.unknown => '-',
    };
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
        color: sel ? Gb.shade : null,
        child: Row(children: [
          SizedBox(width: 8, child: sel ? const PixelCursor(size: 7) : null),
          SizedBox(width: 24, child: Text(e.label, style: Gb.text(size: 7.5))),
          SizedBox(
            width: 16,
            height: 16,
            child: e.seen
                ? PixelImage(e.species.iconAsset,
                    size: 16, palette: e.species.palette)
                : Center(
                    child: Text('?', style: Gb.text(size: 9, color: Gb.mid)),
                  ),
          ),
          SizedBox(
            width: 10,
            child: Text(mark, style: Gb.text(size: 9, color: color)),
          ),
          const SizedBox(width: 2),
          Expanded(
            child: AutoFitText(name, style: Gb.text(size: 7.5), color: color),
          ),
        ]),
      ),
    );
  }

  Widget _detailBody() {
    final entries = _entries;
    if (entries.isEmpty) return const SizedBox.shrink();
    final e = entries[_cursor.clamp(0, entries.length - 1)];
    final sp = e.species;
    final area = TownMap.areaFor(sp.id, c.state.gameVersion);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Text('No.${e.label}', style: Gb.text(size: 8)),
          const Spacer(),
          Text(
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
                      child: Text('?', style: Gb.text(size: 28)),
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
        Expanded(
          child: area.isNotEmpty
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(Data.string('dex_area', 'AREA'),
                        style: Gb.text(size: 7, color: Gb.mid)),
                    const SizedBox(height: 1),
                    TownMapView(nests: area, height: 58),
                  ]),
                  const SizedBox(width: 4),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.topLeft,
                      child: SizedBox(
                        width: 82,
                        child: Text(
                          e.seen
                              ? sp.description
                              : Data.string(
                                  'dex_unknown',
                                  'Ainda não há dados sobre esta criatura.',
                                ),
                          style: Gb.text(size: 7),
                        ),
                      ),
                    ),
                  ),
                ])
              : LayoutBuilder(
                  builder: (context, constraints) => Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topLeft,
                          child: SizedBox(
                            width: constraints.maxWidth,
                            child: Text(
                              e.seen
                                  ? sp.description
                                  : Data.string(
                                      'dex_unknown',
                                      'Ainda não há dados sobre esta criatura.',
                                    ),
                              style: Gb.text(size: 7),
                            ),
                          ),
                        ),
                      ),
                      Text(
                        Data.string('dex_area_unknown', 'ÁREA DESCONHECIDA'),
                        style: Gb.text(size: 7, color: Gb.mid),
                      ),
                    ],
                  ),
                ),
        ),
        Text(Data.string('dex_cry_hint', 'A: cry   B: voltar'),
            style: Gb.text(size: 7, color: Gb.mid)),
      ],
    );
  }
}
