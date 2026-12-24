/// Nomes em português dos mapas para menus, QA e viagem.
library;

// Traduções fixas de nomes de mapas conhecidos.
const Map<String, String> _mapNamesPt = {
  'pallet_town': 'Cidade Pallet',
  'viridian_city': 'Cidade Viridian',
  'pewter_city': 'Cidade Pewter',
  'cerulean_city': 'Cidade Cerulean',
  'lavender_town': 'Cidade Lavanda',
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
  'oaks_lab': 'Laboratório do Carvalho',
  'celadon_mansion_roof_house': 'Cobertura da Mansão de Celadon',
  'mt_moon_pokecenter': 'Centro Pokémon do Monte Lua',
  'fighting_dojo': 'Dojô de Karatê',
  'cinnabar_lab_fossil_room': 'Laboratório de Fósseis de Cinnabar',
  'game_corner_prize_room': 'Casa de Prêmios do Cassino',
};

// Abreviações de andares usadas no fim dos ids.
const Map<String, String> _floorSuffixes = {
  '1f': '1F',
  '2f': '2F',
  '3f': '3F',
  '4f': '4F',
  '5f': '5F',
  '6f': '6F',
  '7f': '7F',
  '8f': '8F',
  '9f': '9F',
  '10f': '10F',
  '11f': '11F',
  'b1f': 'B1F',
  'b2f': 'B2F',
  'b3f': 'B3F',
  'b4f': 'B4F',
};

const List<String> _prefixes = [
  'mt_moon_',
  'rock_tunnel_',
  'digletts_cave_',
  'pokemon_tower_',
  'silph_co_',
  'seafoam_islands_',
  'victory_road_',
  'cerulean_cave_',
  'safari_zone_',
  'pokemon_mansion_',
];

// Monta um nome legível em português a partir do id.
String mapNamePt(String mapId, {String? fallback}) {
  final known = _mapNamesPt[mapId];
  if (known != null) return known;
  final route = RegExp(r'^route_(\d+)(?:$|_)').firstMatch(mapId);
  if (route != null) {
    final suffix = mapId.substring(route.end);
    final label = 'Rota ${route.group(1)}';
    if (suffix.isEmpty) return label;
    final floor = _floorSuffixes[suffix];
    if (floor != null) return '$label $floor';
    return '$label ${suffix.replaceAll('_', ' ')}';
  }
  for (final prefix in _prefixes) {
    if (!mapId.startsWith(prefix)) continue;
    final base = _mapNamesPt[prefix.substring(0, prefix.length - 1)];
    if (base == null) continue;
    final suffix = mapId.substring(prefix.length);
    final floor = _floorSuffixes[suffix];
    if (floor != null) return '$base $floor';
    final special = switch ((prefix, suffix)) {
      ('safari_zone_', 'east') => 'Leste',
      ('safari_zone_', 'west') => 'Oeste',
      ('safari_zone_', 'north') => 'Norte',
      ('safari_zone_', 'center') => 'Centro',
      _ => null,
    };
    if (special != null) return '$base $special';
    return '$base ${suffix.replaceAll('_', ' ')}';
  }
  if (fallback != null && fallback.isNotEmpty) return fallback;
  return mapId.replaceAll('_', ' ');
}
