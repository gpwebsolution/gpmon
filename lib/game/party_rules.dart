/// Regras de equipe válida para batalhas e para o PC.
library;

import 'models.dart';

// Regras compartilhadas de equipe para batalha e PC.
class PartyRules {
  PartyRules._();

  // Verifica se o time tem pelo menos um Pokémon vivo.
  static bool hasUsableCreature(Iterable<Creature> team) =>
      team.any((c) => !c.fainted);

  static bool hasUsable(GameState state) => hasUsableCreature(state.team);

  /// Selvagens, treinadores e estáticos só podem começar com alguém apto.
  static bool canBattle(GameState state) => hasUsable(state);

  /// Depositar não pode deixar o time sem nenhum POKéMON apto.
  static bool canDeposit(GameState state, int teamIndex) {
    if (teamIndex < 0 || teamIndex >= state.team.length) return false;
    if (state.team.length <= 1) return false;
    final remaining = [...state.team]..removeAt(teamIndex);
    return hasUsableCreature(remaining);
  }
}
