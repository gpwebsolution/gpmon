/// Golpes de campo (HMs) e itens de mundo: bicicleta, vara, corda e doce.
library;

import 'models.dart';

enum FieldMove { cut, surf, strength, flash }

extension FieldMoveX on FieldMove {
  /// Ids aceitos: a v1 usa nomes pt-BR e a Gen 1 usa o slug do Red.
  Set<String> get moveIds => switch (this) {
        FieldMove.cut => const {'corte', 'cut'},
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

/// Regras puras de disponibilidade dos golpes/itens de campo.
class FieldMoves {
  static bool knows(GameState state, FieldMove move) => state.team.any((c) =>
      !c.fainted && c.moves.any((slot) => move.moveIds.contains(slot.id)));

  static Set<FieldMove> available(GameState state) => {
        for (final move in FieldMove.values)
          if (knows(state, move)) move,
      };

  /// Surf vale pelo golpe/HM ou pela flag concedida pela história.
  static bool canSurf(GameState state) =>
      knows(state, FieldMove.surf) ||
      (FieldMove.surf.storyFlag.isNotEmpty &&
          state.flags.contains(FieldMove.surf.storyFlag));

  static bool canCut(GameState state) => knows(state, FieldMove.cut);
  static bool canStrength(GameState state) => knows(state, FieldMove.strength);
  static bool canFlash(GameState state) => knows(state, FieldMove.flash);

  static bool hasBicycle(GameState state) => state.itemCount('bicycle') > 0;
  static bool canRideBike(GameState state) =>
      hasBicycle(state) && state.flags.contains('bike');
  static bool canFish(GameState state) => state.itemCount('rod') > 0;
  static bool hasEscapeRope(GameState state) =>
      state.itemCount('escape_rope') > 0;

  /// Monta/desmonta a bicicleta (se ela estiver na mochila).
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
