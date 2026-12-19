/// GPDex: lista de espécies vistas/capturadas e ficha detalhada.
library;

import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/dex_logic.dart';
import '../game/dex_sources.dart';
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
  bool _filterRare = false;
  bool _detailInfo = false;
  int _cursor = 0;

  GameController get c => widget.ctrl;

  List<DexEntry> get _allEntries => buildDex(c.state);
  bool _hasShinyOwned(String speciesId) {
    for (final cr in c.state.team) {
      if (cr.speciesId == speciesId && cr.shiny) return true;
    }
    for (final box in c.state.boxes) {
      for (final cr in box) {
        if (cr.speciesId == speciesId && cr.shiny) return true;
      }
    }
    return false;
  }

  List<DexEntry> get _entries => _filterRare
      ? _allEntries.where((e) => e.species.isRare).toList()
      : _allEntries;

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

  void _toggleFilter() {
    AudioService.instance.sfx('sfx_cursor');
    setState(() {
      _filterRare = !_filterRare;
      _cursor = 0;
    });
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
      if (b == Btn.left || b == Btn.right) {
        AudioService.instance.sfx('sfx_cursor');
        setState(() => _detailInfo = !_detailInfo);
        return;
      }
      if (b == Btn.b) {
        AudioService.instance.sfx('sfx_cancel');
        setState(() {
          _detail = false;
          _detailInfo = false;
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
    if (b == Btn.left || b == Btn.right) {
      _toggleFilter();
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
        _detailInfo = false;
      });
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
          Text(Data.string('dex_title', 'GPDEX'), style: Gb.text(size: 9)),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: _toggleFilter,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0),
              decoration: BoxDecoration(
                color: _filterRare ? Gb.ink : null,
                border: Border.all(color: Gb.mid, width: 1),
              ),
              child: Text(
                _filterRare
                    ? Data.string('dex_filter_rare', 'RARAS')
                    : Data.string('dex_filter_all', 'TODAS'),
                style: Gb.text(
                  size: 6,
                  color: _filterRare ? Gb.bg : Gb.mid,
                ),
              ),
            ),
          ),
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
          if (e.seen && _hasShinyOwned(e.species.id)) ...[
            const SizedBox(width: 1),
            Text('★', style: Gb.text(size: 7, color: const Color(0xFFE0A000))),
          ],
          if (e.species.isRare) ...[
            const SizedBox(width: 2),
            _rarityBadge(e.species),
            const SizedBox(width: 2),
          ],
        ]),
      ),
    );
  }

  Widget _rarityBadge(Species sp) {
    final legendary = sp.rarity == Rarity.legendary;
    final label = legendary
        ? Data.string('dex_legendary_badge', 'LEND.')
        : Data.string('dex_rare_badge', 'RARA');
    return Row(mainAxisSize: MainAxisSize.min, children: [
      CustomPaint(
        size: const Size(8, 8),
        painter: _RaritySealPainter(legendary: legendary),
      ),
      const SizedBox(width: 1),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 1),
        color: Gb.ink,
        child: Text(label, style: Gb.text(size: 5.5, color: Gb.bg)),
      ),
    ]);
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
          if (sp.isRare) ...[
            const SizedBox(width: 4),
            _rarityBadge(sp),
          ],
          if (e.caught && _hasShinyOwned(sp.id)) ...[
            const SizedBox(width: 3),
            Text('★', style: Gb.text(size: 7, color: const Color(0xFFE0A000))),
          ],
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
        Expanded(child: _detailBodySection(e, sp, area)),
        Text(
          Data.string('dex_cry_hint', 'A: cry  < >: página  B: voltar'),
          style: Gb.text(size: 7, color: Gb.mid),
        ),
      ],
    );
  }

  Widget _detailBodySection(DexEntry e, Species sp, List<TownMapPoint> area) {
    final rarity = Data.rarityFor(sp.id);
    final chance = rarity?.maxChance;
    final title = _detailInfo
        ? Data.string('dex_data_title', 'DADOS')
        : Data.string('dex_find_title', 'ONDE ENCONTRAR');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          GestureDetector(
            onTap: () {
              AudioService.instance.sfx('sfx_cursor');
              setState(() => _detailInfo = !_detailInfo);
            },
            child: Text(
              title,
              style: Gb.text(size: 7, color: Gb.mid),
            ),
          ),
          const Spacer(),
          if (!_detailInfo && chance != null)
            Text(
              Data.format(
                'dex_chance',
                {'value': (chance * 100).toStringAsFixed(1)},
                'ENCONTRO ${(chance * 100).toStringAsFixed(1)}%',
              ),
              style: Gb.text(size: 6, color: Gb.mid),
            ),
        ]),
        const SizedBox(height: 1),
        Expanded(
          child:
              _detailInfo ? _descriptionPage(e, sp, area) : _findPage(sp, area),
        ),
      ],
    );
  }

  Widget _findPage(Species sp, List<TownMapPoint> area) {
    final lines = habitatLines(
      Data.rarityFor(sp.id),
      version: c.state.gameVersion,
    );
    final list = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 1),
            child: AutoFitText(line, style: Gb.text(size: 6)),
          ),
      ],
    );
    if (area.isEmpty) return list;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: list),
        const SizedBox(width: 3),
        TownMapView(nests: area, height: 34),
      ],
    );
  }

  Widget _descriptionPage(DexEntry e, Species sp, List<TownMapPoint> area) {
    final text = e.seen
        ? sp.description
        : Data.string(
            'dex_unknown',
            'Ainda não há dados sobre esta criatura.',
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
                child: Text(text, style: Gb.text(size: 7)),
              ),
            ),
          ),
          if (area.isEmpty)
            Text(
              Data.string('dex_area_unknown', 'ÁREA DESCONHECIDA'),
              style: Gb.text(size: 6, color: Gb.mid),
            ),
        ],
      ),
    );
  }
}

/// Ícone 8×8 próprio dos raros (violeta) e lendários (dourado).
class _RaritySealPainter extends CustomPainter {
  const _RaritySealPainter({required this.legendary});
  final bool legendary;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = Paint()
      ..isAntiAlias = false
      ..color = legendary ? const Color(0xFF8A5800) : const Color(0xFF4C288C);
    final light = Paint()
      ..isAntiAlias = false
      ..color = legendary ? const Color(0xFFFFE060) : const Color(0xFFD8B8FF);
    const rows = [
      '..LDDL..',
      '.LDLLDL.',
      'LDLLLLDL',
      'LDLLLLDL',
      'LDLLLLDL',
      'LDLLLLDL',
      '.LDLLDL.',
      '..LDDL..'
    ];
    for (var y = 0; y < rows.length; y++) {
      final row = rows[y];
      for (var x = 0; x < row.length; x++) {
        final ch = row[x];
        if (ch == '.') continue;
        canvas.drawRect(Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1),
            ch == 'D' ? dark : light);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RaritySealPainter old) =>
      old.legendary != legendary;
}
