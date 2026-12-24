/// Mapa-múndi nativo 160×144 com cursor e ícones de ninho.
library;

import 'package:flutter/material.dart';
import '../game/town_map.dart';
import 'fx/native_sheet.dart';
import 'fx/palette_image.dart';
import 'fx/phase5_palettes.dart';

class TownMapView extends StatelessWidget {
  final TownMapPoint? cursor;
  final List<TownMapPoint> nests;
  final double height;

  const TownMapView({
    super.key,
    this.cursor,
    this.nests = const [],
    this.height = 144,
  });

  @override
  Widget build(BuildContext context) {
    final scale = height / 144.0;
    // Camadas do mapa: imagem, ninhos e cursor.
    final map = Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        PaletteImage(
          asset: 'assets/images/ui/town_map.png',
          width: 160,
          height: 144,
          palette: Phase5Palettes.townMap,
        ),
        for (final p in nests)
          if (p.x >= 0 && p.x < 20 && p.y >= 0 && p.y < 18)
            Positioned(
              left: p.x * 8 + 16,
              top: p.y * 8 + 8,
              child: NativeSheetImage(
                asset: 'assets/images/ui/mon_nest_icon.png',
                palette: Phase5Palettes.townMap,
                srcX: 0,
                srcY: 0,
                srcW: 8,
                srcH: 8,
                width: 8,
                height: 8,
              ),
            ),
        // Desenha o cursor na posição atual do mapa.
        if (cursor != null)
          Positioned(
            left: cursor!.x * 8 + 12,
            top: cursor!.y * 8 + 4,
            child: NativeSheetImage(
              asset: 'assets/images/ui/town_map_cursor.png',
              palette: Phase5Palettes.townMap,
              srcX: 0,
              srcY: 0,
              srcW: 16,
              srcH: 16,
              width: 16,
              height: 16,
            ),
          ),
      ],
    );
    // Ajusta o tamanho mantendo a proporção original.
    if (scale == 1) {
      return SizedBox(width: 160, height: 144, child: map);
    }
    return SizedBox(
      width: 160 * scale,
      height: height,
      child: FittedBox(
        fit: BoxFit.contain,
        alignment: Alignment.topLeft,
        child: SizedBox(width: 160, height: 144, child: map),
      ),
    );
  }
}
