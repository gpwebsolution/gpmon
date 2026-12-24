/// Tabelas de renderização pré-computadas por mapa.
///
/// O mundo é redesenhado a 60 FPS; criar [Rect]s e reconstruir a lista de
/// placas a cada frame gerava lixo desnecessário. Este cache é montado uma
/// única vez em `_loadMap` e devolve sempre as mesmas instâncias.
library;

import 'dart:ui' show Rect;

import 'map_models.dart';

// Guarda retângulos e máscaras para desenhar sem alocar.
class MapRenderCache {
  MapRenderCache._({
    required this.width,
    required this.tileSources,
    required this.tileDestinations,
    required this.waterCoast,
    required this.coastMasks,
    required this.signTiles,
    required this.plateTriggers,
  });

  /// Largura do mapa (em tiles), usada para indexar as listas lineares.
  final int width;

  /// Retângulos de origem (16×16) para cada índice do tileset.
  final List<Rect> tileSources;

  /// Retângulos de destino por posição `y * width + x` do mapa.
  final List<Rect> tileDestinations;

  /// `true` quando a água encosta em terra firme (usa a arte de costa).
  final List<bool> waterCoast;

  /// Máscara de 8 vizinhos de terra para cada tile de água (0..255).
  final List<int> coastMasks;

  /// Posições `(x, y)` de placas/sinais desenhados no mapa.
  final List<(int, int)> signTiles;

  /// Gatilhos com `visual: plate` (desenhados como placa de pressão).
  final List<TriggerDef> plateTriggers;

  // Retângulo neutro para índices inválidos.
  static final Rect _fallback = Rect.fromLTWH(0, 0, 16, 16);

  // Pré-computa fontes, destinos e máscaras do mapa.
  factory MapRenderCache.build(MapDef map) {
    var maxTile = 0;
    for (final t in map.ground) {
      if (t > maxTile) maxTile = t;
    }
    final count = maxTile + 1 > map.tileCount ? maxTile + 1 : map.tileCount;
    final size = map.tilesetTileSize.toDouble();
    final columns = map.tilesetColumns > 0 ? map.tilesetColumns : count;
    final sources = List<Rect>.generate(
      count < 1 ? 1 : count,
      (i) => Rect.fromLTWH(
        (i % columns) * size,
        (i ~/ columns) * size,
        size,
        size,
      ),
      growable: false,
    );
    final destinations = List<Rect>.generate(
      map.width * map.height,
      (i) {
        final x = i % map.width;
        final y = i ~/ map.width;
        return Rect.fromLTWH(x * 16.0, y * 16.0, 16, 16);
      },
      growable: false,
    );
    // Vizinhos usados para montar a máscara de costa.
    const neighbors = [
      (0, -1),
      (1, -1),
      (1, 0),
      (1, 1),
      (0, 1),
      (-1, 1),
      (-1, 0),
      (-1, -1),
    ];
    // Calcula máscara de 8 bits apenas para tiles água.
    final masks = List<int>.generate(
      map.width * map.height,
      (i) {
        final x = i % map.width;
        final y = i ~/ map.width;
        if (map.tileAt(x, y) != 3) return 0;
        var mask = 0;
        for (var bit = 0; bit < neighbors.length; bit++) {
          final (dx, dy) = neighbors[bit];
          final t = map.tileAt(x + dx, y + dy);
          if (t >= 0 && t != 3) mask |= 1 << bit;
        }
        return mask;
      },
      growable: false,
    );
    final coast = [for (final m in masks) m != 0];

    // Reúne coordenadas de placas declaradas no mapa.
    final signs = <(int, int)>[];
    for (final key in {...map.signs.keys, ...map.signScripts.keys}) {
      final parts = key.split(',');
      if (parts.length != 2) continue;
      final x = int.tryParse(parts[0]);
      final y = int.tryParse(parts[1]);
      if (x != null && y != null) signs.add((x, y));
    }

    return MapRenderCache._(
      width: map.width,
      tileSources: sources,
      tileDestinations: destinations,
      waterCoast: coast,
      coastMasks: masks,
      signTiles: signs,
      plateTriggers: [
        for (final t in map.triggers)
          if (t.visual == 'plate') t,
      ],
    );
  }

  // Devolve retângulo de origem com fallback seguro.
  Rect source(int tile) =>
      tile >= 0 && tile < tileSources.length ? tileSources[tile] : _fallback;

  Rect destination(int x, int y) {
    if (x < 0 || y < 0 || x >= width) return _fallback;
    final index = y * width + x;
    return index < tileDestinations.length
        ? tileDestinations[index]
        : _fallback;
  }

  int coastMask(int x, int y) {
    if (x < 0 || y < 0 || x >= width) return 0;
    final index = y * width + x;
    return index >= 0 && index < coastMasks.length ? coastMasks[index] : 0;
  }

  bool isCoast(int x, int y) {
    if (x < 0 || y < 0 || x >= width) return false;
    final index = y * width + x;
    return index < waterCoast.length && waterCoast[index];
  }
}
