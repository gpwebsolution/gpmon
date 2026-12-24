/// Golpes de campo (HMs) e itens de mundo: bicicleta, vara, corda e doce.
library;

import 'maps.dart';
import 'models.dart';

// Golpes que podem ser usados fora da batalha.
enum FieldMove { cut, fly, surf, strength, flash }

// Traduz cada golpe de campo para os ids aceitos.
extension FieldMoveX on FieldMove {
  /// Ids aceitos: a v1 usa nomes pt-BR e a Gen 1 usa o slug do Red.
  Set<String> get moveIds => switch (this) {
        FieldMove.cut => const {'corte', 'cut'},
        FieldMove.fly => const {'fly'},
        FieldMove.surf => const {'surf'},
        FieldMove.strength => const {'forca', 'strength'},
        FieldMove.flash => const {'flash'},
      };

  String get moveId => moveIds.first;

  /// Flag histórica de Surf mantida para saves/conteúdo antigos.
  String get storyFlag => switch (this) {
        FieldMove.surf => 'surf',
        _ => '',
      };
}

/// Destino de VOAR extraído de `data/maps/special_warps.asm` (Gen 1).
// Destino de voo com mapa e coordenadas de chegada.
class FlyWarp {
  final String mapId;
  final int x;
  final int y;
  const FlyWarp(this.mapId, this.x, this.y);
}

/// Os 11 destinos de Fly do Red na ordem de `FlyWarpDataPtr`.
// Todas as cidades para onde é possível voar.
const Map<String, FlyWarp> flyWarps = {
  'pallet_town': FlyWarp('pallet_town', 5, 6),
  'viridian_city': FlyWarp('viridian_city', 23, 26),
  'pewter_city': FlyWarp('pewter_city', 13, 26),
  'cerulean_city': FlyWarp('cerulean_city', 19, 18),
  'lavender_town': FlyWarp('lavender_town', 3, 6),
  'vermilion_city': FlyWarp('vermilion_city', 11, 4),
  'celadon_city': FlyWarp('celadon_city', 41, 10),
  'fuchsia_city': FlyWarp('fuchsia_city', 19, 28),
  'cinnabar_island': FlyWarp('cinnabar_island', 11, 12),
  'indigo_plateau': FlyWarp('indigo_plateau', 9, 6),
  'saffron_city': FlyWarp('saffron_city', 9, 30),
};

/// Regras puras de disponibilidade dos golpes/itens de campo.
class FieldMoves {
  // Verifica se algum Pokémon vivo conhece o golpe.
  static bool knows(GameState state, FieldMove move) => state.team.any((c) =>
      !c.fainted && c.moves.any((slot) => move.moveIds.contains(slot.id)));

  /// Insígnia do Red exigida pelo HM (`start_sub_menus.asm`).
  static int requiredBadge(FieldMove move) => switch (move) {
        FieldMove.cut => 1,
        FieldMove.fly => 2,
        FieldMove.strength => 3,
        FieldMove.surf => 4,
        FieldMove.flash => 0,
      };

  static bool hasBadgeFor(GameState state, FieldMove move) =>
      state.hasBadge(requiredBadge(move));

  static bool _knowsAndBadge(GameState state, FieldMove move) =>
      knows(state, move) && hasBadgeFor(state, move);

  static Set<FieldMove> available(GameState state) => {
        for (final move in FieldMove.values)
          if (_knowsAndBadge(state, move)) move,
      };

  /// Surf vale pelo golpe/HM com a Insígnia da Alma ou pela flag histórica.
  static bool canSurf(GameState state) =>
      _knowsAndBadge(state, FieldMove.surf) ||
      (FieldMove.surf.storyFlag.isNotEmpty &&
          state.flags.contains(FieldMove.surf.storyFlag));

  static bool canCut(GameState state) => _knowsAndBadge(state, FieldMove.cut);
  static bool canStrength(GameState state) =>
      _knowsAndBadge(state, FieldMove.strength);
  static bool canFlash(GameState state) =>
      _knowsAndBadge(state, FieldMove.flash);

  /// O Red só deixa voar de mapas externos (`CheckIfInOutsideMap`).
  static bool isOutsideMap(GameState state) {
    if (!Maps.isLoaded) return false;
    final map = Maps.all[state.mapId];
    if (map == null) return false;
    final tileset = map.properties['tileset']?.toString();
    return tileset == 'OVERWORLD' || tileset == 'PLATEAU';
  }

  static bool canFly(GameState state) =>
      _knowsAndBadge(state, FieldMove.fly) &&
      isOutsideMap(state) &&
      visitedTowns(state).isNotEmpty;

  static bool canUse(GameState state, FieldMove move) => switch (move) {
        FieldMove.cut => canCut(state),
        FieldMove.fly => canFly(state),
        FieldMove.surf => canSurf(state),
        FieldMove.strength => canStrength(state),
        FieldMove.flash => canFlash(state),
      };

  static String visitedFlag(String mapId) => 'visited:$mapId';

  static bool isFlyTown(String mapId) => flyWarps.containsKey(mapId);

  /// Marca a cidade como visitada (o Red faz isso ao carregar o mapa).
  static void markTownVisited(GameState state, String mapId) {
    if (isFlyTown(mapId)) state.flags.add(visitedFlag(mapId));
  }

  /// Cidades já visitadas, na ordem do mapa do Red.
  static List<FlyWarp> visitedTowns(GameState state) => [
        for (final entry in flyWarps.entries)
          if (state.flags.contains(visitedFlag(entry.key))) entry.value,
      ];

  static bool hasBicycle(GameState state) => state.itemCount('bicycle') > 0;
  static bool canRideBike(GameState state) =>
      hasBicycle(state) && state.flags.contains('bike');

  /// Melhor vara de pesca na mochila (`super_rod` > `good_rod` > `old_rod`).
  static String? bestRod(GameState state) {
    for (final id in ['super_rod', 'good_rod', 'old_rod', 'rod']) {
      if (state.itemCount(id) > 0) return id;
    }
    return null;
  }

  static bool canFish(GameState state) => bestRod(state) != null;

  /// Monta/desmonta a bicicleta (se ela estiver na mochila).
  // Liga ou desliga a bicicleta usando uma flag do estado.
  static bool toggleBike(GameState state) {
    if (!hasBicycle(state)) return false;
    if (state.flags.contains('bike')) {
      state.flags.remove('bike');
    } else {
      state.flags.add('bike');
    }
    return true;
  }
}
