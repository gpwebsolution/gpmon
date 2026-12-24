/// Paleta SGB de cada mapa do Red e atlas variantes do mundo.
///
/// A tabela é gerada por `tools/build_map_palettes.py` a partir de
/// `constants/map_constants.asm` e `SetPal_Overworld` (pokered). Em runtime
/// escolhemos o atlas `gen1_<paleta>.png` por mapa; no modo VERDE (GB) o
/// mundo usa `gen1_dmg.png`, ignorando a paleta colorida.
library;

import 'dart:convert';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;

// Escolhe a paleta de cores e o atlas de cada mapa.
class MapPalettes {
  MapPalettes._();

  static const String asset = 'assets/data/gen1/map_palettes.json';
  static const String defaultPalette = 'route';
  static const String defaultPattern = 'gen1_{palette}.png';
  static const String defaultDmgAtlas = 'gen1_dmg.png';

  static Map<String, String> _byMap = const {};
  static List<String> _keys = const [];
  static String _pattern = defaultPattern;
  static String _dmgAtlas = defaultDmgAtlas;
  static String _fallback = defaultPalette;
  static bool _loaded = false;

  static bool get isLoaded => _loaded;

  static List<String> get keys => List.unmodifiable(_keys);

  static String get dmgAtlas => _dmgAtlas;

  static String get fallback => _fallback;

  // Lê o arquivo de paletas e guarda os nomes para uso.
  static Future<void> load({AssetBundle? bundle}) async {
    final raw = await (bundle ?? rootBundle).loadString(asset);
    final doc = jsonDecode(raw);
    if (doc is! Map) {
      throw const FormatException('map_palettes.json inválido');
    }
    final meta = doc['meta'];
    final maps = doc['maps'];
    if (meta is! Map || maps is! Map) {
      throw const FormatException('map_palettes.json sem meta/maps');
    }
    final keys = meta['palettes'];
    _keys = keys is List ? [for (final k in keys) k.toString()] : const [];
    _pattern = (meta['atlasPattern'] ?? defaultPattern).toString();
    _dmgAtlas = (meta['dmgAtlas'] ?? defaultDmgAtlas).toString();
    _fallback = (meta['fallback'] ?? defaultPalette).toString();
    _byMap = {
      for (final entry in maps.entries)
        entry.key.toString(): entry.value.toString(),
    };
    _loaded = true;
  }

  // Devolve a paleta do mapa ou uma padrão se faltar.
  static String paletteFor(String mapId) => _byMap[mapId] ?? _fallback;

  static String atlasForPalette(String palette) =>
      _pattern.replaceAll('{palette}', palette);

  static String atlasForMap(String mapId) => atlasForPalette(paletteFor(mapId));

  /// Todas as imagens de atlas que o mundo precisa pré-carregar.
  static Set<String> atlasImages() => {
        for (final key in _keys) atlasForPalette(key),
        _dmgAtlas,
      };
}
