/// Regras puras do Modo Teste (QA): nomes/teleporte, flags e estáticos.
library;

import 'dart:convert';
import 'maps.dart';

const Map<String, String> _mapNamesPt = {
  'pallet_town': 'Vila Pallet',
  'viridian_city': 'Cidade Viridian',
  'pewter_city': 'Cidade Pewter',
  'cerulean_city': 'Cidade Cerulean',
  'lavender_town': 'Vila Lavender',
  'vermilion_city': 'Cidade Vermilion',
  'celadon_city': 'Cidade Celadon',
  'fuchsia_city': 'Cidade Fuchsia',
  'cinnabar_island': 'Ilha Cinnabar',
  'indigo_plateau': 'Platô Índigo',
  'saffron_city': 'Cidade Saffron',
  'viridian_forest': 'Floresta de Viridian',
  'mt_moon': 'Monte Lua',
  'rock_tunnel': 'Túnel Rocha',
  'digletts_cave': 'Caverna dos Diglett',
  'pokemon_tower': 'Torre Pokémon',
  'silph_co': 'Silph Co.',
  'power_plant': 'Usina Elétrica',
  'seafoam_islands': 'Ilhas Seafoam',
  'victory_road': 'Estrada da Vitória',
  'cerulean_cave': 'Caverna de Cerulean',
  'safari_zone': 'Zona do Safari',
};

const Map<String, List<String>> mapAliases = {
  'pallet_town': ['Pallet Town', 'Vila Pallet', 'PALLET'],
  'viridian_city': ['Viridian City', 'Cidade Viridian', 'VIRIDIAN'],
  'pewter_city': ['Pewter City', 'Cidade Pewter', 'PEWTER'],
  'cerulean_city': ['Cerulean City', 'Cidade Cerulean', 'CERULEAN'],
  'lavender_town': ['Lavender Town', 'Vila Lavender', 'LAVENDER'],
  'vermilion_city': ['Vermilion City', 'Cidade Vermilion', 'VERMILION'],
  'celadon_city': ['Celadon City', 'Cidade Celadon', 'CELADON'],
  'fuchsia_city': ['Fuchsia City', 'Cidade Fuchsia', 'FUCHSIA'],
  'cinnabar_island': ['Cinnabar Island', 'Ilha Cinnabar', 'CINNABAR'],
  'indigo_plateau': ['Indigo Plateau', 'Platô Índigo', 'INDIGO'],
  'saffron_city': ['Saffron City', 'Cidade Saffron', 'SAFFRON'],
};

String testMapNamePt(MapDef map) {
  final known = _mapNamesPt[map.id];
  if (known != null) return known;
  final route = RegExp(r'^route_(\d+)$').firstMatch(map.id);
  if (route != null) return 'Rota ${route.group(1)}';
  return map.name;
}

String _foldForSearch(String value) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const to = 'aaaaaeeeeiiiiooooouuuuc';
  final buffer = StringBuffer();
  for (final rune in value.toLowerCase().runes) {
    final ch = String.fromCharCode(rune);
    final index = from.indexOf(ch);
    buffer.write(index >= 0 ? to[index] : ch);
  }
  return buffer.toString();
}

bool mapMatchesQuery(MapDef map, String query) {
  final words = _foldForSearch(query)
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return true;
  final blob = _foldForSearch([
    map.id,
    map.name,
    testMapNamePt(map),
    ...?mapAliases[map.id],
  ].join(' '));
  return words.every(blob.contains);
}

List<MapDef> testMapsFor(String query) {
  final maps = Maps.all.values.where((m) => mapMatchesQuery(m, query)).toList()
    ..sort((a, b) {
      final byName = _foldForSearch(testMapNamePt(a))
          .compareTo(_foldForSearch(testMapNamePt(b)));
      return byName != 0 ? byName : a.id.compareTo(b.id);
    });
  return maps;
}

/// Primeiro tile andável e sem interação (fora de água, warps e NPCs).
({int x, int y}) safeTestEntry(MapDef map) {
  final warps = {for (final w in map.warps) '${w.x},${w.y}'};
  final npcs = {for (final n in map.npcs) '${n.x},${n.y}'};
  final items = {for (final i in map.items) '${i.x},${i.y}'};
  for (var y = 0; y < map.height; y++) {
    for (var x = 0; x < map.width; x++) {
      if (map.isSolid(x, y) || map.isWater(x, y)) continue;
      final key = '$x,$y';
      if (warps.contains(key) || npcs.contains(key) || items.contains(key)) {
        continue;
      }
      if (map.isTallGrass(x, y)) continue;
      return (x: x, y: y);
    }
  }
  for (var y = 0; y < map.height; y++) {
    for (var x = 0; x < map.width; x++) {
      if (map.isSolid(x, y) || map.isWater(x, y)) continue;
      return (x: x, y: y);
    }
  }
  return (x: 1, y: 1);
}

/// Flags de progresso aplicadas pelo atalho de QA (não inclui `static:`).
const Set<String> testStoryFlags = {
  'intro',
  'starter',
  'event_got_pokedex',
  'event_got_hm05',
  'event_got_itemfinder',
  'event_got_exp_all',
  'event_got_tm13',
  'event_got_tm48',
  'event_got_tm49',
  'status:wstatusflags1:bit_gave_saffron_guards_drink',
  'EVENT_MANSION_SWITCH_ON',
  'EVENT_1ST_LOCK_OPENED',
  'EVENT_2ND_LOCK_OPENED',
};

final RegExp _flagPattern = RegExp(
    r'(?:event_[A-Za-z0-9_]+|EVENT_[A-Za-z0-9_]+|status:[A-Za-z0-9_:]+)');

/// Coleta flags de evento citadas nos mapas (para QA) sem marcar estáticos.
Set<String> collectTestModeFlags() {
  final out = <String>{...testStoryFlags};
  if (!Maps.isLoaded) return out;
  for (final map in Maps.all.values) {
    final text = StringBuffer()..write(jsonEncode(map.properties));
    for (final n in map.npcs) {
      text.write(jsonEncode(n.properties));
    }
    for (final item in map.items) {
      if (item.flag != null) text.write(' ${item.flag}');
    }
    for (final t in map.triggers) {
      if (t.onceFlag != null) text.write(' ${t.onceFlag}');
    }
    for (final match in _flagPattern.allMatches(text.toString())) {
      final flag = match.group(0)!;
      if (flag.startsWith('static:')) continue;
      if (flag.startsWith('trash:second:')) continue;
      out.add(flag);
    }
  }
  return out;
}

const Set<String> staticResetFlags = {
  'event_got_eevee',
  'event_got_fossil',
  'event_got_hitmon',
};

bool isResettableStaticFlag(String flag) =>
    flag.startsWith('static:') || staticResetFlags.contains(flag);
