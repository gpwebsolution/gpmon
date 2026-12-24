/// Registro dos mapas Gen 1 carregados de assets/maps/gen1/*.json.
library;

import 'package:flutter/services.dart' show AssetBundle;
import 'map_palettes.dart';
import 'world/tiled_loader.dart';
import 'world/map_models.dart';

export 'world/map_models.dart';

// Guarda os mapas carregados para uso em todo o jogo.
class Maps {
  Maps._();

  static final Map<String, MapDef> _all = {};

  static bool get isLoaded => _all.isNotEmpty;

  static Map<String, MapDef> get all => Map.unmodifiable(_all);

  /// Carrega os 222 mapas reais do Red de `assets/maps/gen1/`.
  static Future<void> load({AssetBundle? bundle}) async {
    await MapPalettes.load(bundle: bundle);
    await _load(TiledMapLoader(bundle: bundle, base: 'assets/maps/gen1'));
  }

  // Lê todos os mapas do índice e monta o registro.
  static Future<void> _load(TiledMapLoader loader) async {
    final ids = await loader.loadIndex();
    final loaded = <String, MapDef>{};
    for (final id in ids) {
      loaded[id] = await loader.load(id);
    }
    _all
      ..clear()
      ..addAll(loaded);
  }

  // Busca um mapa pelo id, avisando se ainda não carregou.
  static MapDef get(String id) {
    final map = _all[id];
    if (map == null) {
      throw StateError(
          'Mapa desconhecido: $id. Chame await Maps.load() antes.');
    }
    return map;
  }
}
