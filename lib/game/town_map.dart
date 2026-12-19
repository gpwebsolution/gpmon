/// Coordenadas do mapa-múndi gen 1 e localização de espécies (GPDEX AREA).
library;

import 'data.dart';
import 'maps.dart';

class TownMapPoint {
  final int x;
  final int y;
  const TownMapPoint(this.x, this.y);

  String get key => '$x,$y';

  @override
  bool operator ==(Object other) =>
      other is TownMapPoint && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);
}

class TownMapArea {
  final String mapId;
  final String name;
  final List<TownMapPoint> points;
  const TownMapArea(this.mapId, this.name, this.points);
}

class TownMap {
  TownMap._();

  /// Cidades e rotas externas (data/maps/town_map_entries.asm).
  static const Map<String, TownMapPoint> outdoor = {
    'pallet_town': TownMapPoint(2, 11),
    'viridian_city': TownMapPoint(2, 8),
    'pewter_city': TownMapPoint(2, 3),
    'cerulean_city': TownMapPoint(10, 2),
    'lavender_town': TownMapPoint(14, 5),
    'vermilion_city': TownMapPoint(10, 9),
    'celadon_city': TownMapPoint(7, 5),
    'fuchsia_city': TownMapPoint(8, 13),
    'cinnabar_island': TownMapPoint(2, 15),
    'indigo_plateau': TownMapPoint(0, 2),
    'saffron_city': TownMapPoint(10, 5),
    'route_1': TownMapPoint(2, 10),
    'route_2': TownMapPoint(2, 6),
    'route_3': TownMapPoint(4, 3),
    'route_4': TownMapPoint(8, 2),
    'route_5': TownMapPoint(10, 3),
    'route_6': TownMapPoint(10, 8),
    'route_7': TownMapPoint(8, 5),
    'route_8': TownMapPoint(13, 5),
    'route_9': TownMapPoint(13, 2),
    'route_10': TownMapPoint(14, 4),
    'route_11': TownMapPoint(12, 9),
    'route_12': TownMapPoint(14, 9),
    'route_13': TownMapPoint(13, 11),
    'route_14': TownMapPoint(11, 12),
    'route_15': TownMapPoint(10, 13),
    'route_16': TownMapPoint(5, 5),
    'route_17': TownMapPoint(4, 8),
    'route_18': TownMapPoint(6, 13),
    'route_19': TownMapPoint(6, 15),
    'route_20': TownMapPoint(4, 15),
    'route_21': TownMapPoint(2, 13),
    'route_22': TownMapPoint(0, 8),
    'route_23': TownMapPoint(0, 6),
    'route_24': TownMapPoint(10, 1),
    'route_25': TownMapPoint(11, 0),
  };

  /// Entradas internas usadas pelas tabelas de encontro/pesca.
  static const Map<String, List<TownMapPoint>> indoor = {
    'viridian_forest': [TownMapPoint(2, 4)],
    'mt_moon_1f': [TownMapPoint(6, 2)],
    'mt_moon_b1f': [TownMapPoint(6, 2)],
    'mt_moon_b2f': [TownMapPoint(6, 2)],
    'rock_tunnel_1f': [TownMapPoint(14, 3)],
    'rock_tunnel_b1f': [TownMapPoint(14, 3)],
    'pokemon_tower_1f': [TownMapPoint(15, 5)],
    'pokemon_tower_2f': [TownMapPoint(15, 5)],
    'pokemon_tower_3f': [TownMapPoint(15, 5)],
    'pokemon_tower_4f': [TownMapPoint(15, 5)],
    'pokemon_tower_5f': [TownMapPoint(15, 5)],
    'pokemon_tower_6f': [TownMapPoint(15, 5)],
    'pokemon_tower_7f': [TownMapPoint(15, 5)],
    'safari_zone_center': [TownMapPoint(8, 12)],
    'safari_zone_east': [TownMapPoint(8, 12)],
    'safari_zone_north': [TownMapPoint(8, 12)],
    'safari_zone_west': [TownMapPoint(8, 12)],
    'seafoam_islands_1f': [TownMapPoint(5, 15)],
    'seafoam_islands_b1f': [TownMapPoint(5, 15)],
    'seafoam_islands_b2f': [TownMapPoint(5, 15)],
    'seafoam_islands_b3f': [TownMapPoint(5, 15)],
    'seafoam_islands_b4f': [TownMapPoint(5, 15)],
    'pokemon_mansion_1f': [TownMapPoint(2, 15)],
    'pokemon_mansion_2f': [TownMapPoint(2, 15)],
    'pokemon_mansion_3f': [TownMapPoint(2, 15)],
    'pokemon_mansion_b1f': [TownMapPoint(2, 15)],
    'power_plant': [TownMapPoint(15, 4)],
    'digletts_cave': [TownMapPoint(3, 4)],
    'victory_road_1f': [TownMapPoint(0, 4)],
    'victory_road_2f': [TownMapPoint(0, 4)],
    'victory_road_3f': [TownMapPoint(0, 4)],
    'cerulean_cave_1f': [TownMapPoint(9, 1)],
    'cerulean_cave_2f': [TownMapPoint(9, 1)],
    'cerulean_cave_b1f': [TownMapPoint(9, 1)],
    'sea_routes': [TownMapPoint(6, 15), TownMapPoint(4, 15)],
    'cerulean_gym': [TownMapPoint(10, 2)],
    'vermilion_dock': [TownMapPoint(10, 9)],
  };

  static List<TownMapPoint> pointsFor(String mapId) {
    final direct = outdoor[mapId];
    if (direct != null) return [direct];
    return indoor[mapId] ?? const [];
  }

  /// Coordenada de um mapa externo ou interno (ou null se não aparece).
  static TownMapPoint? pointFor(String mapId) {
    final points = pointsFor(mapId);
    return points.isEmpty ? null : points.first;
  }

  static bool isWaterMap(MapDef map) {
    for (var i = 0; i < map.ground.length; i++) {
      if (map.ground[i] == 3) return true;
    }
    return false;
  }

  /// Localizações nativas de uma espécie para o GPDEX AREA.
  ///
  /// Inclui grama/água (`wild_*.json`), Super Rod por grupo de mapa e
  /// Old/Good Rod (que funcionam em qualquer mapa com água). Cerulean Cave é
  /// omitida como no Red (`DisplayWildLocations` compara com $19).
  static List<TownMapPoint> areaFor(String speciesId, String version) {
    final found = <String, TownMapPoint>{};
    final order = <String>[];

    void add(String mapId) {
      for (final p in pointsFor(mapId)) {
        if (p.x == 9 && p.y == 1) continue;
        if (found.containsKey(p.key)) continue;
        found[p.key] = p;
        order.add(p.key);
      }
    }

    final wild = Data.encountersFor(version);
    for (final entry in wild.entries) {
      if (!entry.value.slots.any((slot) => slot.species == speciesId)) continue;
      final mapId = entry.key.replaceFirst(RegExp(r'_water$'), '');
      add(mapId);
    }

    final fishing = Data.fishing;
    final superRod = fishing['super_rod'];
    if (superRod != null) {
      for (final entry in superRod.mapGroups.entries) {
        final group = superRod.groups[entry.value];
        if (group == null) continue;
        if (group.any((slot) => slot.species == speciesId)) add(entry.key);
      }
    }

    final oldRod = fishing['old_rod'];
    final goodRod = fishing['good_rod'];
    final rodMatch =
        (oldRod?.slots.any((s) => s.species == speciesId) ?? false) ||
            (goodRod?.slots.any((s) => s.species == speciesId) ?? false);
    if (rodMatch && Maps.isLoaded) {
      final water = <MapDef>[
        for (final map in Maps.all.values)
          if (isWaterMap(map)) map,
      ]..sort((a, b) => a.id.compareTo(b.id));
      for (final map in water) {
        add(map.id);
      }
    }

    return [for (final key in order) found[key]!];
  }

  /// Locais com nome para exibição auxiliar (AREA).
  static List<TownMapArea> areasFor(String speciesId, String version) {
    final byMap = <String>{};
    final result = <TownMapArea>[];
    for (final entry in _areaMapIds(speciesId, version)) {
      for (final point in pointsFor(entry)) {
        final id = '$entry:${point.x},${point.y}';
        if (!byMap.add(id)) continue;
        result.add(TownMapArea(entry, _displayName(entry), [point]));
      }
    }
    return result;
  }

  static String _displayName(String mapId) {
    if (!Maps.isLoaded || !Maps.all.containsKey(mapId)) {
      return mapId.replaceAll('_', ' ').toUpperCase();
    }
    return Maps.get(mapId).name.toUpperCase();
  }

  static Iterable<String> _areaMapIds(String speciesId, String version) sync* {
    final out = <String>[];
    final wild = Data.encountersFor(version);
    for (final entry in wild.entries) {
      if (!entry.value.slots.any((slot) => slot.species == speciesId)) continue;
      out.add(entry.key.replaceFirst(RegExp(r'_water$'), ''));
    }
    final superRod = Data.fishing['super_rod'];
    if (superRod != null) {
      for (final entry in superRod.mapGroups.entries) {
        final group = superRod.groups[entry.value];
        if (group != null && group.any((s) => s.species == speciesId)) {
          out.add(entry.key);
        }
      }
    }
    yield* out;
  }
}
