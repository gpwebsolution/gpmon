/// Condições de status da Gen 1.
///
/// Fontes:
/// - `engine/battle/core.asm` (`CheckPlayerStatusConditions`,
///   `HandlePoisonBurnLeechSeed`).
/// - `engine/battle/effects.asm` (`SleepEffect`, `PoisonEffect`,
///   `FreezeBurnParalyzeEffect`, `StatModifierUpEffect`).
///
/// Regras confirmadas no pokered:
/// - Sono: contador 1..7; ao chegar a 0 o Pokémon acorda e **perde o turno**.
/// - Congelamento: não age até ser descongelado por golpe de fogo.
/// - Paralisia: 25% de ficar totalmente paralisado; Velocidade vira `>>2`
///   (mínimo 1) — ver `TurnOrderGen1`.
/// - Veneno/queimadura: `maxHP/16` (mínimo 1) por turno; Tóxico multiplica
///   pelo contador crescente.
/// - Imunidade de status por **tipo do golpe**: um golpe do mesmo tipo do alvo
///   não aplica queimadura/congelamento/paralisia (ex.: Body Slam não paralisa
///   Normal). Thunder Wave é a exceção: não afeta Ground, mas afeta Electric.
library;

import 'rng.dart';
import 'type_chart.dart';

// Todos os status principais que podem durar em batalha.
enum StatusCondition { none, sleep, poison, burn, freeze, paralysis }

// Guarda o status atual e contadores de sono e tóxico.
class StatusState {
  const StatusState({
    this.condition = StatusCondition.none,
    this.sleepTurnsLeft = 0,
    this.toxicCounter = 0,
    this.badlyPoisoned = false,
  });

  final StatusCondition condition;
  final int sleepTurnsLeft;
  final int toxicCounter;
  final bool badlyPoisoned;

  // Atalhos para checar o status sem repetir comparações.
  bool get hasMajorStatus => condition != StatusCondition.none;
  bool get isAsleep => condition == StatusCondition.sleep;
  bool get isFrozen => condition == StatusCondition.freeze;
  bool get isBurnt => condition == StatusCondition.burn;
  bool get isPoisoned => condition == StatusCondition.poison;

  // Cria uma cópia alterando apenas os campos informados.
  StatusState copyWith({
    StatusCondition? condition,
    int? sleepTurnsLeft,
    int? toxicCounter,
    bool? badlyPoisoned,
  }) {
    return StatusState(
      condition: condition ?? this.condition,
      sleepTurnsLeft: sleepTurnsLeft ?? this.sleepTurnsLeft,
      toxicCounter: toxicCounter ?? this.toxicCounter,
      badlyPoisoned: badlyPoisoned ?? this.badlyPoisoned,
    );
  }
}

// Resultado do dano de veneno/queimadura no fim do turno.
class ResidualResult {
  const ResidualResult({required this.state, required this.damage});

  final StatusState state;
  final int damage;
}

class SleepTick {
  const SleepTick({required this.state, required this.woke});

  final StatusState state;
  final bool woke;
}

class StatusGen1 {
  const StatusGen1._();

  /// Sorteia 1..7 como `BattleRandom & 7`, rejeitando 0.
  static int rollSleepTurns(GameRng rng) {
    int turns;
    do {
      turns = rng.nextInt(8);
    } while (turns == 0);
    return turns;
  }

  // O tipo do alvo e o tipo do golpe definem imunidades a status.
  static bool blocksStatus({
    required StatusCondition incoming,
    required PokemonType moveType,
    required List<PokemonType> targetTypes,
    bool dedicatedStatusMove = false,
    bool toxic = false,
  }) {
    switch (incoming) {
      case StatusCondition.none:
        return true;
      case StatusCondition.poison:
        return targetTypes.contains(PokemonType.poison);
      case StatusCondition.burn:
      case StatusCondition.freeze:
      case StatusCondition.paralysis:
        // Golpe dedicado tem regra própria: Thunder Wave não pega Ground.
        if (dedicatedStatusMove) {
          return incoming == StatusCondition.paralysis &&
              moveType == PokemonType.electric &&
              targetTypes.contains(PokemonType.ground);
        }
        return targetTypes.contains(moveType);
      case StatusCondition.sleep:
        return false;
    }
  }

  /// Aplica um status se o alvo ainda não tiver um e se não for imune.
  /// Retorna o estado original quando bloqueado.
  static StatusState tryApply({
    required StatusState target,
    required StatusCondition incoming,
    required PokemonType moveType,
    required List<PokemonType> targetTypes,
    required GameRng rng,
    bool dedicatedStatusMove = false,
    bool toxic = false,
  }) {
    // Não sobrescreve status existente nem aplica status "nenhum".
    if (incoming == StatusCondition.none || target.hasMajorStatus) {
      return target;
    }
    if (blocksStatus(
      incoming: incoming,
      moveType: moveType,
      targetTypes: targetTypes,
      dedicatedStatusMove: dedicatedStatusMove,
      toxic: toxic,
    )) {
      return target;
    }
    // Cada status guarda dados diferentes ao ser aplicado.
    switch (incoming) {
      case StatusCondition.sleep:
        return target.copyWith(
          condition: StatusCondition.sleep,
          sleepTurnsLeft: rollSleepTurns(rng),
        );
      case StatusCondition.poison:
        return target.copyWith(
          condition: StatusCondition.poison,
          toxicCounter: 0,
          badlyPoisoned: toxic,
        );
      case StatusCondition.burn:
      case StatusCondition.freeze:
      case StatusCondition.paralysis:
        return target.copyWith(condition: incoming);
      case StatusCondition.none:
        return target;
    }
  }

  /// Decrementa o contador de sono no início do turno.
  /// Quando chega a 0, o Pokémon acorda **e não age nesse turno**.
  static SleepTick tickSleep(StatusState state) {
    if (!state.isAsleep) {
      return SleepTick(state: state, woke: false);
    }
    // Se o contador zerar, acorda e ainda perde o turno.
    final remaining = state.sleepTurnsLeft - 1;
    if (remaining <= 0) {
      return SleepTick(
        state: state.copyWith(
          condition: StatusCondition.none,
          sleepTurnsLeft: 0,
        ),
        woke: true,
      );
    }
    return SleepTick(
      state: state.copyWith(sleepTurnsLeft: remaining),
      woke: false,
    );
  }

  /// Um golpe de fogo com chance de queimar descongela o alvo.
  static StatusState thawOnFire(
    StatusState state,
    PokemonType moveType, {
    bool canBurn = true,
  }) {
    if (!state.isFrozen || moveType != PokemonType.fire || !canBurn) {
      return state;
    }
    return state.copyWith(condition: StatusCondition.none);
  }

  /// Dano residual de veneno/queimadura de um turno.
  static ResidualResult residual({
    required int maxHp,
    required StatusState state,
  }) {
    if (!state.isPoisoned && !state.isBurnt) {
      return ResidualResult(state: state, damage: 0);
    }
    var damage = maxHp ~/ 16;
    if (damage < 1) damage = 1;

    var next = state;
    // Tóxico aumenta o dano a cada turno.
    if (state.isPoisoned && state.badlyPoisoned) {
      final counter = state.toxicCounter + 1;
      next = state.copyWith(toxicCounter: counter);
      damage *= counter;
    }
    return ResidualResult(state: next, damage: damage);
  }

  /// Chance de paralisia total: `BattleRandom < 25 percent` (= 63/256).
  static bool isFullyParalyzed(GameRng rng) => rng.nextInt(256) < 63;
}

/// Confusão é um status volátil (some ao trocar de Pokémon).
// Confusão é temporária e pode fazer o Pokémon se machucar.
class ConfusionGen1 {
  const ConfusionGen1._();

  /// Contador 2..5, como `(BattleRandom & 3) + 2`.
  static int rollTurns(GameRng rng) => 2 + rng.nextInt(4);

  /// Decrementa no início do turno; `snapped` quando o contador zera.
  static ({int turnsLeft, bool snapped}) tick(int turnsLeft) {
    final remaining = turnsLeft - 1;
    return (turnsLeft: remaining < 0 ? 0 : remaining, snapped: remaining <= 0);
  }

  /// O Pokémon se machuca quando `BattleRandom >= 50 percent + 1` (= 128).
  static bool selfHit(GameRng rng) => rng.nextInt(256) >= 128;
}
