/// Dano de veneno fora de batalha (`engine/events/poison.asm`).
library;

import 'data.dart';
import 'models.dart';
import 'party_rules.dart';

// Resume o dano de veneno causado em um passo.
class PoisonTickResult {
  final bool anyPoisoned;
  final int damaged;
  final List<String> faintedNames;
  final bool blackout;

  const PoisonTickResult({
    this.anyPoisoned = false,
    this.damaged = 0,
    this.faintedNames = const [],
    this.blackout = false,
  });
}

// Cuida do veneno que age fora das batalhas.
class PoisonService {
  PoisonService._();

  /// Executa a checagem do passo [step] (1-based). O Red aplica a cada 4 passos.
  static PoisonTickResult onStep(GameState state, int step) {
    if (state.team.isEmpty) return const PoisonTickResult();
    final anyPoisoned = state.team.any(
      (c) => c.status == Status.poison || c.status == Status.toxic,
    );
    final faintedNames = <String>[];
    var damaged = 0;
    // O dano só acontece a cada quatro passos andados.
    if (step > 0 && step % 4 == 0) {
      for (final c in state.team) {
        if (c.status != Status.poison && c.status != Status.toxic) continue;
        if (c.fainted) continue;
        c.hp = c.hp > 0 ? c.hp - 1 : 0;
        damaged++;
        if (c.hp <= 0) {
          c.hp = 0;
          faintedNames.add(c.name);
        }
      }
    }
    return PoisonTickResult(
      anyPoisoned: anyPoisoned,
      damaged: damaged,
      faintedNames: faintedNames,
      blackout: !PartyRules.hasUsable(state),
    );
  }
}
